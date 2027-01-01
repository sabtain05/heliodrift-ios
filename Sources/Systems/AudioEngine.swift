import AVFoundation
import Foundation

final class FlightAudioEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let lock = NSLock()

    // Shared synthesis parameters
    private var masterFade: Float = 0.0
    private var speedNorm: Float = 0.35
    private var boostFade: Float = 0.0
    private var bankLoad: Float = 0.0
    private var cloudImmersion: Float = 0.0
    private var rwrAlert: Float = 0.0
    private var gpwsAlert: Float = 0.0

    // One-shot envelope triggers
    private var flareEnv: Float = 0.0
    private var launchEnv: Float = 0.0
    private var boomEnv: Float = 0.0

    // Continuous oscillator & filter states
    private var rngState: UInt32 = 135791
    private var lp1: Float = 0.0
    private var lp2: Float = 0.0
    private var lp3: Float = 0.0
    private var fanPhase: Float = 0.0
    private var turbinePhase: Float = 0.0
    private var subPhase: Float = 0.0
    private var rwrClock: Float = 0.0
    private var gpwsClock: Float = 0.0
    private var started = false

    func startIfNeeded() {
        guard !started else { return }
        started = true

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Audio session activation is best-effort on Simulator
        }

        let sampleRate = 44100.0
        guard let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1) else { return }

        let node = AVAudioSourceNode(format: format) { [weak self] _, _, frameCount, audioBufferList -> OSStatus in
            guard let self = self else { return noErr }
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            guard let outData = ablPointer[0].mData?.assumingMemoryBound(to: Float.self) else { return noErr }

            self.lock.lock()
            let master = self.masterFade
            let spd = self.speedNorm
            let ab = self.boostFade
            let bank = self.bankLoad
            let cloud = self.cloudImmersion
            let rwr = self.rwrAlert
            let gpws = self.gpwsAlert
            var flare = self.flareEnv
            var launch = self.launchEnv
            var boom = self.boomEnv
            self.lock.unlock()

            let invSr = Float(1.0 / sampleRate)
            let twoPi = Float.pi * 2.0
            let fanFreq = 135.0 + spd * 115.0
            let turbineFreq = 1150.0 + spd * 1280.0
            let subFreq = 56.0 + spd * 24.0

            for i in 0..<Int(frameCount) {
                self.rngState = self.rngState &* 1664525 &+ 1013904223
                let noise = (Float(self.rngState & 0xFFFF) / 32768.0) - 1.0

                self.lp1 += (noise - self.lp1) * 0.16
                self.lp2 += (self.lp1 - self.lp2) * 0.055
                self.lp3 += (self.lp2 - self.lp3) * 0.022

                self.fanPhase += twoPi * fanFreq * invSr
                if self.fanPhase > twoPi { self.fanPhase -= twoPi }
                self.turbinePhase += twoPi * turbineFreq * invSr
                if self.turbinePhase > twoPi { self.turbinePhase -= twoPi }
                self.subPhase += twoPi * subFreq * invSr
                if self.subPhase > twoPi { self.subPhase -= twoPi }

                let coreJet = (self.lp3 * 0.90 + self.lp2 * 0.44 + sin(self.fanPhase) * 0.09) * (0.32 + spd * 0.34)
                let whine = sin(self.turbinePhase) * (0.045 + spd * 0.065)
                let reheat = (self.lp3 * 1.25 + sin(self.subPhase) * 0.24 + self.lp1 * 0.18) * ab * 0.42
                let wind = (noise - self.lp1) * (0.06 + spd * 0.14 + bank * 0.05 + cloud * 0.08)

                var cockpit: Float = 0.0
                if rwr > 0.25 {
                    self.rwrClock += invSr
                    let period = 0.46 - (0.31 * rwr)
                    if self.rwrClock >= period { self.rwrClock -= period }
                    if self.rwrClock < 0.09 {
                        let f: Float = self.rwrClock < 0.045 ? 1180.0 : 1520.0
                        cockpit += sin(twoPi * f * self.rwrClock) * (0.14 + rwr * 0.12)
                    }
                } else {
                    self.rwrClock = 0.0
                }

                if gpws > 0.30 {
                    self.gpwsClock += invSr
                    let period = 0.55 - (0.33 * gpws)
                    if self.gpwsClock >= period { self.gpwsClock -= period }
                    if self.gpwsClock < 0.14 {
                        let f: Float = self.gpwsClock < 0.07 ? 780.0 : 520.0
                        cockpit += sin(twoPi * f * self.gpwsClock) * (0.16 + gpws * 0.12)
                    }
                } else {
                    self.gpwsClock = 0.0
                }

                var sfx: Float = 0.0
                if flare > 0.001 {
                    sfx += (noise * 0.45 + sin(self.fanPhase * 1.4) * 0.35) * flare * 0.48
                    flare *= 0.99965
                }
                if launch > 0.001 {
                    sfx += (self.lp1 * 0.72 + sin(self.turbinePhase * 0.7) * 0.18) * launch * 0.58
                    launch *= 0.99978
                }
                if boom > 0.001 {
                    sfx += (self.lp3 * 1.45 + sin(self.subPhase * 0.8) * 0.55) * boom * 0.82
                    boom *= 0.99990
                }

                let sample = (coreJet + whine + reheat + wind + cockpit) * master + sfx
                outData[i] = max(-0.95, min(0.95, sample))
            }

            self.lock.lock()
            self.flareEnv = flare
            self.launchEnv = launch
            self.boomEnv = boom
            self.lock.unlock()
            return noErr
        }

        self.sourceNode = node
        engine.attach(node)
        engine.connect(node, to: engine.mainMixerNode, format: format)
        try? engine.start()
    }

    func update(
        state: GameState,
        speedKmh: Float,
        boostActive: Bool,
        bankAngle: Float,
        cloudImmersion: Float,
        missileAlert: Float,
        terrainWarning: Float,
        dt: Float
    ) {
        let targetFade: Float = state == .playing ? 1.0 : (state == .paused ? 0.14 : 0.0)
        let spd = min(max((speedKmh - FlightConfig.speedMinKmh) / (FlightConfig.speedMaxKmh - FlightConfig.speedMinKmh), 0.0), 1.0)
        let bank = min(max(abs(bankAngle) / 0.68, 0.0), 1.0)

        lock.lock()
        masterFade += (targetFade - masterFade) * min(max(dt * 3.2, 0.0), 1.0)
        boostFade += ((boostActive ? 1.0 : 0.0) - boostFade) * min(max(dt * 4.5, 0.0), 1.0)
        speedNorm = spd
        bankLoad = bank
        self.cloudImmersion = cloudImmersion
        rwrAlert = state == .playing ? missileAlert : 0.0
        gpwsAlert = state == .playing ? terrainWarning : 0.0
        lock.unlock()
    }

    func triggerFlare() {
        lock.lock()
        flareEnv = 1.0
        lock.unlock()
    }

    func triggerInterceptorLaunch() {
        lock.lock()
        launchEnv = 1.0
        lock.unlock()
    }

    func triggerBoom() {
        lock.lock()
        boomEnv = 1.0
        lock.unlock()
    }

    func stop() {
        engine.stop()
        started = false
    }
}
