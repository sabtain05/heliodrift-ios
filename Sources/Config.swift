import Foundation
import simd

enum FlightConfig {
    static let worldMaxX: Float = 68.0
    static let worldMinY: Float = -18.0
    static let worldMaxY: Float = 62.0

    static let speedMinKmh: Float = 480.0
    static let speedCruiseKmh: Float = 840.0
    static let speedMaxKmh: Float = 1480.0
    static let speedToWorld: Float = 0.088

    static let maxMissiles: Int = 6
    static let maxFlares: Int = 18
    static let maxInterceptors: Int = 8
    static let maxCloudClusters: Int = 28
    static let puffsPerCluster: Int = 5
    static let maxStars: Int = 160

    static let terrainChunks: Int = 8
    static let terrainGridX: Int = 46
    static let terrainGridZ: Int = 14
    static let terrainWidth: Float = 720.0
    static let terrainChunkLength: Float = 94.0

    static let flareCooldown: Float = 2.6
    static let interceptorCooldown: Float = 2.2
}
