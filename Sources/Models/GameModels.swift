import Foundation
import SceneKit
import simd

enum GameState: Int {
    case title = 0
    case playing = 1
    case paused = 2
    case crashed = 3
}

enum CrashReason: Int {
    case none = 0
    case terrain = 1
    case missile = 2
}

enum TimePhase: Int {
    case morning = 0
    case noon = 1
    case evening = 2
    case night = 3

    var displayName: String {
        switch self {
        case .morning: return "MORNING"
        case .noon: return "NOON"
        case .evening: return "EVENING"
        case .night: return "NIGHT"
        }
    }
}

struct TimeOfDayState {
    var localHours: Float = 12.0
    var hour: Int = 12
    var minute: Int = 0
    var phase: TimePhase = .noon
    var skyZenith: SIMD3<Float> = SIMD3(0.085, 0.360, 0.760)
    var skyMid: SIMD3<Float> = SIMD3(0.280, 0.620, 0.920)
    var skyHorizon: SIMD3<Float> = SIMD3(0.740, 0.870, 0.970)
    var sunDir: SIMD3<Float> = SIMD3(0.15, 0.65, -0.74)
    var sunColor: SIMD3<Float> = SIMD3(1.0, 0.98, 0.93)
    var ambientColor: SIMD3<Float> = SIMD3(0.56, 0.64, 0.74)
    var fogColor: SIMD3<Float> = SIMD3(0.71, 0.83, 0.94)
    var cloudLitColor: SIMD3<Float> = SIMD3(1.0, 1.0, 1.0)
    var fogStart: Float = 140.0
    var fogEnd: Float = 720.0
    var sunIntensity: Float = 1.15
    var starAlpha: Float = 0.0
    var navLightIntensity: Float = 0.0
}

final class SamMissileEntity {
    var position: SIMD3<Float> = .zero
    var velocity: SIMD3<Float> = .zero
    var age: Float = 0.0
    var turnRate: Float = 3.2
    var decoyFlareIndex: Int = -1
    var tracking: Bool = false
    var decoyed: Bool = false
    var active: Bool = false
    let node: SCNNode

    init(node: SCNNode) {
        self.node = node
        self.node.isHidden = true
    }
}

final class CounterFlareEntity {
    var position: SIMD3<Float> = .zero
    var velocity: SIMD3<Float> = .zero
    var life: Float = 0.0
    var maxLife: Float = 2.2
    var active: Bool = false
    let node: SCNNode

    init(node: SCNNode) {
        self.node = node
        self.node.isHidden = true
    }
}

final class CounterMissileEntity {
    var position: SIMD3<Float> = .zero
    var velocity: SIMD3<Float> = .zero
    var age: Float = 0.0
    var targetMissileIndex: Int = -1
    var active: Bool = false
    let node: SCNNode

    init(node: SCNNode) {
        self.node = node
        self.node.isHidden = true
    }
}

final class HUDTelemetry: ObservableObject {
    @Published var state: GameState = .title
    @Published var crashReason: CrashReason = .none
    @Published var speedKmh: Int = 840
    @Published var altitudeMeters: Int = 5100
    @Published var boostActive: Bool = false
    @Published var phaseName: String = "NOON"
    @Published var clockText: String = "12:00"
    @Published var terrainWarning: Bool = false
    @Published var missileLockWarning: Bool = false
    @Published var flaresReady: Bool = true
    @Published var interceptorReady: Bool = true
    @Published var cloudMistAlpha: Double = 0.0
    @Published var tiltSteeringEnabled: Bool = false
}
