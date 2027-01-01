import CoreMotion
import Foundation
import SceneKit
import UIKit
import simd

final class FlightSceneController: NSObject, SCNSceneRendererDelegate {
    let scene = SCNScene()
    let telemetry: HUDTelemetry
    let audio = FlightAudioEngine()

    private let todSystem = TimeOfDaySystem()
    private let terrainSystem = HimalayanTerrainSystem()
    private let cloudSystem = CloudSystem()
    private let jf17: JF17Rig

    private let cameraNode = SCNNode()
    private let sunLightNode = SCNNode()
    private let ambientLightNode = SCNNode()
    private let starRootNode = SCNNode()
    private var starNodes: [SCNNode] = []

    private var missiles: [SamMissileEntity] = []
    private var flares: [CounterFlareEntity] = []
    private var interceptors: [CounterMissileEntity] = []

    private let motionManager = CMMotionManager()
    private let lightHaptic = UIImpactFeedbackGenerator(style: .medium)
    private let heavyHaptic = UIImpactFeedbackGenerator(style: .heavy)

    // Simulation state
    private var state: GameState = .title
    private var crashReason: CrashReason = .none
    private var playerPos = SIMD3<Float>(0, 28, 0)
    private var playerVel = SIMD3<Float>(0, 0, 0)
    private var speedKmh: Float = FlightConfig.speedCruiseKmh
    private var targetSpeedKmh: Float = FlightConfig.speedCruiseKmh
    private var displaySpeedKmh: Float = FlightConfig.speedCruiseKmh
    private var bankAngle: Float = 0.0
    private var pitchAngle: Float = 0.0
    private var yawAngle: Float = 0.0
    private var camPos = SIMD3<Float>(0, 32, 14.5)
    private var camTarget = SIMD3<Float>(0, 28, -45)
    private var camRoll: Float = 0.0

    private var distance: Float = 0.0
    private var worldOffsetZ: Float = 0.0
    private var elapsed: Float = 0.0
    private var shakeTimer: Float = 0.0
    private var difficulty: Float = 0.0
    private var cloudImmersion: Float = 0.0
    private var terrainWarning: Float = 0.0
    private var missileAlert: Float = 0.0
    private var flareCooldown: Float = 0.0
    private var interceptorCooldown: Float = 0.0
    private var missileSpawnTimer: Float = 2.8
    private var interceptorWingSide: Int = 0
    private var boostActive: Bool = false

    // Input state
    private var touchSteerX: Float = 0.0
    private var touchSteerY: Float = 0.0
    private var throttleInput: Int = 0
    private var tiltEnabled: Bool = false
    private var lastUpdateTime: TimeInterval = 0
    private var lastSkyUpdateTime: Float = -10.0

    init(telemetry: HUDTelemetry) {
        self.telemetry = telemetry
        self.jf17 = AircraftBuilder.buildJF17()
        super.init()
        setupScene()
    }

    private func setupScene() {
        let camera = SCNCamera()
        camera.fieldOfView = 64.0
        camera.zNear = 0.5
        camera.zFar = 900.0
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(camPos.x, camPos.y, camPos.z)
        scene.rootNode.addChildNode(cameraNode)

        let sunLight = SCNLight()
        sunLight.type = .directional
        sunLight.intensity = 1200
        sunLightNode.light = sunLight
        scene.rootNode.addChildNode(sunLightNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.intensity = 520
        ambientLightNode.light = ambient
        scene.rootNode.addChildNode(ambientLightNode)

        scene.rootNode.addChildNode(terrainSystem.rootNode)
        scene.rootNode.addChildNode(cloudSystem.rootNode)
        scene.rootNode.addChildNode(jf17.rootNode)
        scene.rootNode.addChildNode(starRootNode)

        buildStarfield()
        buildEntityPools()
        applyAtmosphere(forceSkyTexture: true)
        syncHUD()
    }

    private func buildStarfield() {
        let starGeom = SCNSphere(radius: 1.1)
        let starMat = SCNMaterial()
        starMat.lightingModel = .constant
        starMat.diffuse.contents = UIColor(red: 0.91, green: 0.95, blue: 1.0, alpha: 1.0)
        starMat.emission.contents = UIColor(red: 0.91, green: 0.95, blue: 1.0, alpha: 1.0)
        starGeom.materials = [starMat]

        var seed: UInt32 = 420197
        for _ in 0..<FlightConfig.maxStars {
            seed = seed &* 1664525 &+ 1013904223
            let u = Float(seed & 0xFFFF) / 65535.0
            seed = seed &* 1664525 &+ 1013904223
            let v = Float(seed & 0xFFFF) / 65535.0

            let azim = u * 2.0 * .pi
            let elev = 0.08 + v * 0.88
            let cosE = cos(elev * .pi * 0.5)
            let dir = simd_normalize(SIMD3<Float>(cos(azim) * cosE, sin(elev * .pi * 0.5), sin(azim) * cosE))
            let node = SCNNode(geometry: starGeom)
            node.position = SCNVector3(dir.x * 740.0, dir.y * 740.0, dir.z * 740.0)
            starRootNode.addChildNode(node)
            starNodes.append(node)
        }
    }

    private func buildEntityPools() {
        for _ in 0..<FlightConfig.maxMissiles {
            let n = AircraftBuilder.buildSamMissileNode()
            scene.rootNode.addChildNode(n)
            missiles.append(SamMissileEntity(node: n))
        }
        for _ in 0..<FlightConfig.maxFlares {
            let n = AircraftBuilder.buildFlareNode()
            scene.rootNode.addChildNode(n)
            flares.append(CounterFlareEntity(node: n))
        }
        for _ in 0..<FlightConfig.maxInterceptors {
            let n = AircraftBuilder.buildCounterMissileNode()
            scene.rootNode.addChildNode(n)
            interceptors.append(CounterMissileEntity(node: n))
        }
    }

    // MARK: - Player Actions

    func launchSortie() {
        audio.startIfNeeded()
        state = .playing
        crashReason = .none
        playerPos = SIMD3(0, 28, 0)
        playerVel = .zero
        speedKmh = FlightConfig.speedCruiseKmh
        targetSpeedKmh = FlightConfig.speedCruiseKmh
        displaySpeedKmh = FlightConfig.speedCruiseKmh
        bankAngle = 0
        pitchAngle = 0
        yawAngle = 0
        camRoll = 0
        distance = 0
        difficulty = 0
        shakeTimer = 0
        cloudImmersion = 0
        terrainWarning = 0
        missileAlert = 0
        flareCooldown = 0
        interceptorCooldown = 0
        missileSpawnTimer = 2.6
        boostActive = false
        jf17.rootNode.isHidden = false

        for m in missiles { m.active = false; m.node.isHidden = true }
        for f in flares { f.active = false; f.node.isHidden = true }
        for cm in interceptors { cm.active = false; cm.node.isHidden = true }
        syncHUD()
    }

    func togglePause() {
        if state == .playing { state = .paused }
        else if state == .paused { state = .playing }
        syncHUD()
    }

    func setTouchSteer(x: Float, y: Float) {
        touchSteerX = min(max(x, -1.0), 1.0)
        touchSteerY = min(max(y, -1.0), 1.0)
    }

    func setThrottle(_ value: Int) {
        throttleInput = value
    }

    func toggleTiltSteering() {
        tiltEnabled.toggle()
        if tiltEnabled && motionManager.isDeviceMotionAvailable {
            motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
            motionManager.startDeviceMotionUpdates()
        } else {
            motionManager.stopDeviceMotionUpdates()
        }
        syncHUD()
    }

    func deployFlares() {
        guard state == .playing, flareCooldown <= 0.0 else { return }
        flareCooldown = FlightConfig.flareCooldown
        audio.triggerFlare()
        lightHaptic.impactOccurred()

        var firstFlareIdx = -1
        for k in 0..<3 {
            for (idx, f) in flares.enumerated() where !f.active {
                let spreadX: Float = k == 0 ? -16.0 : (k == 1 ? 16.0 : Float.random(in: -6...6))
                f.active = true
                f.position = SIMD3(playerPos.x, playerPos.y - 0.5, playerPos.z + 1.8)
                f.velocity = SIMD3(spreadX, Float.random(in: -7.5 ... -3.5), Float.random(in: 4.0...9.5))
                f.maxLife = Float.random(in: 2.1...2.7)
                f.life = f.maxLife
                f.node.isHidden = false
                if firstFlareIdx < 0 { firstFlareIdx = idx }
                break
            }
        }

        for m in missiles where m.active && m.tracking {
            if simd_distance(playerPos, m.position) < 320.0 {
                m.tracking = false
                m.decoyed = true
                m.decoyFlareIndex = firstFlareIdx
            }
        }
    }

    func fireAntiMissile() {
        guard state == .playing, interceptorCooldown <= 0.0 else { return }
        interceptorCooldown = FlightConfig.interceptorCooldown
        audio.triggerInterceptorLaunch()
        lightHaptic.impactOccurred()

        var bestTarget = -1
        var bestDist: Float = 1e9
        for (i, m) in missiles.enumerated() where m.active && m.tracking {
            let d = simd_distance(playerPos, m.position)
            if d < bestDist {
                bestDist = d
                bestTarget = i
            }
        }

        for cm in interceptors where !cm.active {
            let wingSign: Float = interceptorWingSide == 0 ? -1.0 : 1.0
            interceptorWingSide = 1 - interceptorWingSide
            cm.active = true
            cm.age = 0.0
            cm.targetMissileIndex = bestTarget
            cm.position = playerPos + SIMD3(wingSign * 1.45, -0.26, 0.35)

            let dir: SIMD3<Float> = bestTarget >= 0
                ? simd_normalize(missiles[bestTarget].position - cm.position)
                : SIMD3(0, 0, -1)
            cm.velocity = dir * 225.0
            cm.node.isHidden = false
            return
        }
    }

    // MARK: - SceneKit Frame Loop

    func renderer(_ renderer: SCNSceneRenderer, updateAtTime time: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = time
            return
        }
        let dt = Float(min(max(time - lastUpdateTime, 0.001), 0.05))
        lastUpdateTime = time
        stepSimulation(dt: dt)
    }

    private func stepSimulation(dt: Float) {
        elapsed += dt
        todSystem.update(dt: dt)
        if elapsed - lastSkyUpdateTime > 1.0 {
            lastSkyUpdateTime = elapsed
            applyAtmosphere(forceSkyTexture: true)
        } else {
            applyAtmosphere(forceSkyTexture: false)
        }

        guard state != .paused else {
            audio.update(state: state, speedKmh: speedKmh, boostActive: false, bankAngle: bankAngle, cloudImmersion: cloudImmersion, missileAlert: 0, terrainWarning: 0, dt: dt)
            return
        }

        var moveZ = speedKmh * FlightConfig.speedToWorld * dt
        if state == .crashed { moveZ *= 0.14 }

        worldOffsetZ += moveZ
        terrainSystem.update(worldOffsetZ: worldOffsetZ)
        let targetImmersion = cloudSystem.update(moveZ: moveZ, dt: dt, playerPos: playerPos, tod: todSystem.state)
        cloudImmersion += (targetImmersion - cloudImmersion) * min(max(dt * 4.5, 0.0), 1.0)

        if state == .title {
            bankAngle = sin(elapsed * 0.72) * 0.24
            pitchAngle = cos(elapsed * 0.55) * 0.06
            yawAngle = -bankAngle * 0.18
            playerPos.x = sin(elapsed * 0.36) * 14.0
            playerPos.y = 30.0 + sin(elapsed * 0.65) * 3.0
            camPos = SIMD3(playerPos.x * 0.78 - bankAngle * 3.0, playerPos.y + 3.8, 13.8)
            camTarget = SIMD3(playerPos.x, playerPos.y + 0.6, -52.0)
            camRoll += (bankAngle * 0.22 - camRoll) * min(max(dt * 4.0, 0.0), 1.0)
            updateVisualNodes()
            syncHUD()
            return
        }

        if state == .crashed {
            shakeTimer = max(0, shakeTimer - dt)
            speedKmh += (0 - speedKmh) * min(max(dt * 2.2, 0.0), 1.0)
            displaySpeedKmh += (speedKmh - displaySpeedKmh) * min(max(dt * 6.0, 0.0), 1.0)
            audio.update(state: state, speedKmh: speedKmh, boostActive: false, bankAngle: bankAngle, cloudImmersion: cloudImmersion, missileAlert: 0, terrainWarning: 0, dt: dt)
            updateVisualNodes()
            syncHUD()
            return
        }

        // Steering: touch drag + optional CoreMotion tilt
        var steerX = touchSteerX
        var steerY = touchSteerY
        if tiltEnabled, let motion = motionManager.deviceMotion {
            steerX = min(max(steerX + Float(motion.gravity.y) * 1.85, -1.0), 1.0)
            steerY = min(max(steerY + Float(-motion.gravity.z - 0.35) * 1.65, -1.0), 1.0)
        }

        flareCooldown = max(0, flareCooldown - dt)
        interceptorCooldown = max(0, interceptorCooldown - dt)

        difficulty = min(max(distance / 9000.0, 0.0), 1.0)
        let baseCruise = FlightConfig.speedCruiseKmh + difficulty * 220.0

        if throttleInput > 0 {
            targetSpeedKmh = FlightConfig.speedMaxKmh
            boostActive = true
        } else if throttleInput < 0 {
            targetSpeedKmh = FlightConfig.speedMinKmh
            boostActive = false
        } else {
            targetSpeedKmh = baseCruise
            boostActive = false
        }

        let accelRate: Float = targetSpeedKmh > speedKmh ? 2.4 : 1.9
        speedKmh += (targetSpeedKmh - speedKmh) * min(max(dt * accelRate, 0.0), 1.0)
        displaySpeedKmh += (speedKmh - displaySpeedKmh) * min(max(dt * 8.0, 0.0), 1.0)
        distance += moveZ

        let latSpeed = 42.0 + difficulty * 10.0
        let vertSpeed = 29.0 + difficulty * 6.0
        playerVel.x += (steerX * latSpeed - playerVel.x) * min(max(dt * 6.8, 0.0), 1.0)
        playerVel.y += (steerY * vertSpeed - playerVel.y) * min(max(dt * 6.8, 0.0), 1.0)

        playerPos.x = min(max(playerPos.x + playerVel.x * dt, -FlightConfig.worldMaxX), FlightConfig.worldMaxX)
        playerPos.y = min(max(playerPos.y + playerVel.y * dt, FlightConfig.worldMinY), FlightConfig.worldMaxY)

        bankAngle += (-steerX * 0.68 - bankAngle) * min(max(dt * 6.2, 0.0), 1.0)
        pitchAngle += (steerY * 0.35 - pitchAngle) * min(max(dt * 6.2, 0.0), 1.0)
        yawAngle += (-steerX * 0.16 - yawAngle) * min(max(dt * 5.0, 0.0), 1.0)

        let desiredCam = SIMD3<Float>(playerPos.x - bankAngle * 3.8, playerPos.y + 3.8 - pitchAngle * 2.6, 13.2 + (boostActive ? 1.8 : 0.0))
        let desiredTgt = SIMD3<Float>(playerPos.x + steerX * 5.5, playerPos.y + 0.9 + steerY * 3.4, -52.0)
        camPos = simd_mix(camPos, desiredCam, SIMD3(repeating: min(max(dt * 6.8, 0.0), 1.0)))
        camTarget = simd_mix(camTarget, desiredTgt, SIMD3(repeating: min(max(dt * 7.8, 0.0), 1.0)))
        camRoll += (bankAngle * 0.24 - camRoll) * min(max(dt * 5.5, 0.0), 1.0)

        // Real Himalayan Terrain Collision (CFIT) & GPWS Proximity Warning
        let wz = -worldOffsetZ
        let hCenter = HimalayanTerrainSystem.sampleHeight(worldX: playerPos.x, worldZ: wz)
        let hLeft = HimalayanTerrainSystem.sampleHeight(worldX: playerPos.x - 2.4, worldZ: wz)
        let hRight = HimalayanTerrainSystem.sampleHeight(worldX: playerPos.x + 2.4, worldZ: wz)
        let hAhead = HimalayanTerrainSystem.sampleHeight(worldX: playerPos.x + playerVel.x * 0.18, worldZ: wz - 14.0)
        let clearanceNow = playerPos.y - max(hCenter, max(hLeft, hRight))
        let minClearance = min(clearanceNow, playerPos.y - hAhead)

        if clearanceNow <= 1.35 {
            triggerCrash(.terrain)
            return
        }

        let targetWarn: Float = minClearance < 12.0 ? min(max(1.0 - (minClearance - 1.35) / 10.65, 0.0), 1.0) : 0.0
        terrainWarning += (targetWarn - terrainWarning) * min(max(dt * 9.0, 0.0), 1.0)

        updateFlares(dt: dt, moveZ: moveZ)
        updateInterceptors(dt: dt)
        updateHeatSeekingMissiles(dt: dt, moveZ: moveZ)

        audio.update(
            state: state,
            speedKmh: speedKmh,
            boostActive: boostActive,
            bankAngle: bankAngle,
            cloudImmersion: cloudImmersion,
            missileAlert: missileAlert,
            terrainWarning: terrainWarning,
            dt: dt
        )

        updateVisualNodes()
        syncHUD()
    }

    private func updateFlares(dt: Float, moveZ: Float) {
        for f in flares where f.active {
            f.life -= dt
            if f.life <= 0 {
                f.active = false
                f.node.isHidden = true
                continue
            }
            f.velocity.y -= 9.5 * dt
            f.position += f.velocity * dt
            f.position.z += moveZ * 0.08
            f.node.position = SCNVector3(f.position.x, f.position.y, f.position.z)
            let s = max(0.2, f.life / f.maxLife)
            f.node.scale = SCNVector3(s, s, s)
        }
    }

    private func updateInterceptors(dt: Float) {
        for cm in interceptors where cm.active {
            cm.age += dt
            if cm.targetMissileIndex < 0 || !missiles[cm.targetMissileIndex].active {
                var nextIdx = -1
                var bestD: Float = 1e9
                for (j, m) in missiles.enumerated() where m.active && m.tracking {
                    let d = simd_distance(cm.position, m.position)
                    if d < bestD { bestD = d; nextIdx = j }
                }
                cm.targetMissileIndex = nextIdx
            }

            if cm.targetMissileIndex >= 0 && missiles[cm.targetMissileIndex].active {
                let tgt = missiles[cm.targetMissileIndex]
                let desired = simd_normalize(tgt.position - cm.position)
                let curDir = simd_normalize(cm.velocity)
                let nextDir = simd_normalize(simd_mix(curDir, desired, SIMD3(repeating: min(max(dt * 10.5, 0.0), 1.0))))
                cm.velocity = nextDir * 235.0
            }

            cm.position += cm.velocity * dt
            cm.node.position = SCNVector3(cm.position.x, cm.position.y, cm.position.z)
            orientNode(cm.node, along: cm.velocity)

            for m in missiles where m.active {
                if simd_distance(cm.position, m.position) < 5.8 {
                    let mid = (cm.position + m.position) * 0.5
                    spawnExplosionBurst(at: mid)
                    m.active = false
                    m.node.isHidden = true
                    cm.active = false
                    cm.node.isHidden = true
                    shakeTimer = max(shakeTimer, 0.24)
                    audio.triggerBoom()
                    lightHaptic.impactOccurred()
                    break
                }
            }

            if cm.age > 3.6 || cm.position.z < -520.0 {
                cm.active = false
                cm.node.isHidden = true
            }
        }
    }

    private func updateHeatSeekingMissiles(dt: Float, moveZ: Float) {
        missileSpawnTimer -= dt
        if missileSpawnTimer <= 0 {
            spawnSamMissile()
            missileSpawnTimer = (4.4 - 2.1 * difficulty) + Float.random(in: 0...1.1)
        }

        let burnerPos = playerPos + SIMD3<Float>(0, 0, 2.38)
        let heatMult: Float = boostActive ? 1.48 : 1.0
        var maxAlert: Float = 0.0

        for m in missiles where m.active {
            m.age += dt
            if m.tracking {
                // Relentless IR heat-seeker locked onto the JF-17's burner heat
                let desired = simd_normalize(burnerPos - m.position)
                var speed = simd_length(m.velocity)
                let targetSpeed = (108.0 + difficulty * 26.0) * (boostActive ? 1.14 : 1.0)
                speed += (targetSpeed - speed) * min(max(dt * 1.8, 0.0), 1.0)
                let curDir = simd_normalize(m.velocity)
                let nextDir = simd_normalize(simd_mix(curDir, desired, SIMD3(repeating: min(max(dt * m.turnRate * heatMult, 0.0), 1.0))))
                m.velocity = nextDir * speed
                m.position += m.velocity * dt
            } else if m.decoyed {
                if m.decoyFlareIndex >= 0 && m.decoyFlareIndex < flares.count && flares[m.decoyFlareIndex].active {
                    let fPos = flares[m.decoyFlareIndex].position
                    let desired = simd_normalize(fPos - m.position)
                    let speed = simd_length(m.velocity)
                    let curDir = simd_normalize(m.velocity)
                    let nextDir = simd_normalize(simd_mix(curDir, desired, SIMD3(repeating: min(max(dt * 6.0, 0.0), 1.0))))
                    m.velocity = nextDir * speed
                    m.position += m.velocity * dt
                    if simd_distance(m.position, fPos) < 4.5 {
                        spawnExplosionBurst(at: m.position)
                        flares[m.decoyFlareIndex].active = false
                        flares[m.decoyFlareIndex].node.isHidden = true
                        m.active = false
                        m.node.isHidden = true
                        audio.triggerBoom()
                        continue
                    }
                } else {
                    m.position += m.velocity * dt
                    m.position.z += moveZ * 0.35
                    if m.position.z > 65.0 || m.age > 10.0 {
                        m.active = false
                        m.node.isHidden = true
                        continue
                    }
                }
            }

            m.node.position = SCNVector3(m.position.x, m.position.y, m.position.z)
            orientNode(m.node, along: m.velocity)

            if m.tracking {
                let dist = simd_distance(burnerPos, m.position)
                let alert = min(max(1.15 - dist / 340.0, 0.30), 1.0)
                if alert > maxAlert { maxAlert = alert }
                if dist < 3.45 || simd_distance(playerPos, m.position) < 3.25 {
                    m.active = false
                    m.node.isHidden = true
                    triggerCrash(.missile)
                    return
                }
            }
        }

        missileAlert += (maxAlert - missileAlert) * min(max(dt * 8.0, 0.0), 1.0)
    }

    private func spawnSamMissile() {
        for m in missiles where !m.active {
            let side: Float = Bool.random() ? -1.0 : 1.0
            let launchX = min(max(playerPos.x + side * Float.random(in: 34...82), -98.0), 98.0)
            let launchZ = -Float.random(in: 320...410)
            let ridgeY = HimalayanTerrainSystem.sampleHeight(worldX: launchX, worldZ: -worldOffsetZ + launchZ)
            let launchY = max(ridgeY + 4.5, Float.random(in: 8...34))

            m.active = true
            m.tracking = true
            m.decoyed = false
            m.decoyFlareIndex = -1
            m.age = 0
            m.turnRate = 3.2 + difficulty * 1.15
            m.position = SIMD3(launchX, launchY, launchZ)
            let burner = playerPos + SIMD3<Float>(0, 0, 2.38)
            m.velocity = simd_normalize(burner - m.position) * (96.0 + difficulty * 26.0)
            m.node.position = SCNVector3(m.position.x, m.position.y, m.position.z)
            m.node.isHidden = false
            return
        }
    }

    private func triggerCrash(_ reason: CrashReason) {
        state = .crashed
        crashReason = reason
        shakeTimer = 0.78
        terrainWarning = 0
        missileAlert = 0
        jf17.rootNode.isHidden = true
        spawnExplosionBurst(at: playerPos)
        audio.triggerBoom()
        heavyHaptic.impactOccurred()
        syncHUD()
    }

    private func spawnExplosionBurst(at pos: SIMD3<Float>) {
        let burst = SCNParticleSystem()
        burst.birthRate = 280
        burst.emissionDuration = 0.14
        burst.loops = false
        burst.particleLifeSpan = 0.65
        burst.particleSize = 0.85
        burst.particleVelocity = 22.0
        burst.particleVelocityVariation = 10.0
        burst.spreadingAngle = 180
        burst.particleColor = UIColor(red: 1.0, green: 0.56, blue: 0.14, alpha: 1.0)
        burst.blendMode = .additive

        let node = SCNNode()
        node.position = SCNVector3(pos.x, pos.y, pos.z)
        node.addParticleSystem(burst)
        scene.rootNode.addChildNode(node)
        node.runAction(SCNAction.sequence([SCNAction.wait(duration: 1.2), SCNAction.removeFromParentNode()]))
    }

    private func orientNode(_ node: SCNNode, along velocity: SIMD3<Float>) {
        let len = simd_length(velocity)
        guard len > 0.001 else { return }
        let d = velocity / len
        node.eulerAngles = SCNVector3(-asin(min(max(d.y, -0.99), 0.99)), atan2(d.x, d.z), 0)
    }

    private func applyAtmosphere(forceSkyTexture: Bool) {
        let tod = todSystem.state
        if forceSkyTexture {
            scene.background.contents = todSystem.makeSkyGradientImage()
        }
        scene.fogColor = UIColor(red: CGFloat(tod.fogColor.x), green: CGFloat(tod.fogColor.y), blue: CGFloat(tod.fogColor.z), alpha: 1.0)
        scene.fogStartDistance = CGFloat(tod.fogStart)
        scene.fogEndDistance = CGFloat(tod.fogEnd)
        scene.fogDensityExponent = 1.6

        sunLightNode.light?.color = UIColor(red: CGFloat(tod.sunColor.x), green: CGFloat(tod.sunColor.y), blue: CGFloat(tod.sunColor.z), alpha: 1.0)
        sunLightNode.light?.intensity = CGFloat(tod.sunIntensity * 1100.0)
        sunLightNode.look(at: SCNVector3(-tod.sunDir.x, -tod.sunDir.y, -tod.sunDir.z))

        ambientLightNode.light?.color = UIColor(red: CGFloat(tod.ambientColor.x), green: CGFloat(tod.ambientColor.y), blue: CGFloat(tod.ambientColor.z), alpha: 1.0)
        ambientLightNode.light?.intensity = 620

        starRootNode.position = cameraNode.position
        starRootNode.isHidden = tod.starAlpha < 0.03
        starRootNode.opacity = CGFloat(tod.starAlpha)
    }

    private func updateVisualNodes() {
        let vib: Float = (boostActive ? 0.055 : 0.018) * sin(elapsed * 58.0)
        jf17.rootNode.position = SCNVector3(playerPos.x, playerPos.y + vib, playerPos.z)
        jf17.rootNode.eulerAngles = SCNVector3(pitchAngle, yawAngle, bankAngle)

        let pulse: Float = 0.88 + sin(elapsed * 54.0) * 0.12
        let flameLen: Float = boostActive ? (2.55 * pulse) : (0.85 * pulse)
        jf17.flameOuterNode.scale = SCNVector3(1.0, flameLen, 1.0)
        jf17.flameOuterNode.geometry?.firstMaterial?.emission.contents = boostActive
            ? UIColor(red: 1.0, green: 0.58, blue: 0.14, alpha: 0.90)
            : UIColor(red: 0.36, green: 0.74, blue: 1.0, alpha: 0.75)
        jf17.flameCoreNode.isHidden = !boostActive

        let nav = todSystem.state.navLightIntensity
        let showNav = nav > 0.05
        jf17.portNavNode.isHidden = !showNav
        jf17.stbdNavNode.isHidden = !showNav
        jf17.tailStrobeNode.isHidden = !showNav || sin(elapsed * 8.5) <= 0.55

        var shake = SIMD3<Float>.zero
        if shakeTimer > 0 {
            let mag = shakeTimer * 0.65
            shake = SIMD3(Float.random(in: -mag...mag), Float.random(in: -mag...mag), 0)
        }
        let cp = camPos + shake
        cameraNode.position = SCNVector3(cp.x, cp.y, cp.z)
        cameraNode.look(at: SCNVector3(camTarget.x, camTarget.y, camTarget.z), up: SCNVector3(sin(camRoll), cos(camRoll), 0), localFront: SCNVector3(0, 0, -1))

        let speedNorm = min(max((speedKmh - FlightConfig.speedMinKmh) / (FlightConfig.speedMaxKmh - FlightConfig.speedMinKmh), 0.0), 1.0)
        cameraNode.camera?.fieldOfView = CGFloat(62.0 + speedNorm * 15.0 + (boostActive ? 5.0 : 0.0))
    }

    private func syncHUD() {
        let tod = todSystem.state
        let kmh = Int(displaySpeedKmh + 0.5)
        let alt = 3200 + Int(playerPos.y * 68.0)
        let clock = String(format: "%02d:%02d", tod.hour, tod.minute)
        let phase = tod.phase.displayName
        let curState = state
        let curCrash = crashReason
        let curBoost = boostActive
        let tWarn = terrainWarning > 0.30
        let mWarn = missileAlert > 0.25
        let fReady = flareCooldown <= 0.01
        let iReady = interceptorCooldown <= 0.01
        let mist = Double(min(max(cloudImmersion * 0.45, 0.0), 0.45))
        let tilt = tiltEnabled

        DispatchQueue.main.async { [weak self] in
            guard let t = self?.telemetry else { return }
            t.state = curState
            t.crashReason = curCrash
            t.speedKmh = kmh
            t.altitudeMeters = alt
            t.boostActive = curBoost
            t.phaseName = phase
            t.clockText = clock
            t.terrainWarning = tWarn
            t.missileLockWarning = mWarn
            t.flaresReady = fReady
            t.interceptorReady = iReady
            t.cloudMistAlpha = mist
            t.tiltSteeringEnabled = tilt
        }
    }
}
