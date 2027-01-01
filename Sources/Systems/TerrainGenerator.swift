import Foundation
import SceneKit
import UIKit
import simd

final class HimalayanTerrainSystem {
    private struct Chunk {
        let node: SCNNode
        var baseWorldZ: Float
    }

    let rootNode = SCNNode()
    private var chunks: [Chunk] = []
    private let sharedMaterial: SCNMaterial

    init() {
        let mat = SCNMaterial()
        mat.lightingModel = .blinn
        mat.isDoubleSided = false
        mat.roughness.contents = 0.88
        mat.specular.contents = UIColor(white: 0.22, alpha: 1.0)
        self.sharedMaterial = mat

        for i in 0..<FlightConfig.terrainChunks {
            let baseZ = 94.0 - Float(i) * FlightConfig.terrainChunkLength
            let geom = buildChunkGeometry(baseWorldZ: baseZ)
            let node = SCNNode(geometry: geom)
            node.position = SCNVector3(0, 0, baseZ)
            rootNode.addChildNode(node)
            chunks.append(Chunk(node: node, baseWorldZ: baseZ))
        }
    }

    func update(worldOffsetZ: Float) {
        guard !chunks.isEmpty else { return }
        var minBaseZ = chunks[0].baseWorldZ
        for c in chunks where c.baseWorldZ < minBaseZ {
            minBaseZ = c.baseWorldZ
        }

        for i in 0..<chunks.count {
            var renderZ = chunks[i].baseWorldZ + worldOffsetZ
            if renderZ - FlightConfig.terrainChunkLength > 96.0 {
                minBaseZ -= FlightConfig.terrainChunkLength
                chunks[i].baseWorldZ = minBaseZ
                chunks[i].node.geometry = buildChunkGeometry(baseWorldZ: minBaseZ)
                renderZ = minBaseZ + worldOffsetZ
            }
            chunks[i].node.position.z = renderZ
        }
    }

    static func sampleHeight(worldX: Float, worldZ: Float) -> Float {
        let vx = valleyCenterX(worldZ)
        let distValley = abs(worldX - vx)

        let warpX = (valueNoise2D(worldX * 0.006 + 11.3, worldZ * 0.006 - 4.7) - 0.5) * 38.0
        let warpZ = (valueNoise2D(worldX * 0.006 - 8.1, worldZ * 0.006 + 19.2) - 0.5) * 38.0

        let majorRidge = ridgedFBM((worldX + warpX) * 0.0068, (worldZ + warpZ) * 0.0068)
        let detailRidge = ridgedFBM(worldX * 0.022 + 5.1, worldZ * 0.022 - 3.4)

        var corridor = min(max((distValley - 36.0) / 145.0, 0.0), 1.0)
        corridor = corridor * corridor * (3.0 - 2.0 * corridor)

        let outerRange = min(max((distValley - 115.0) / 210.0, 0.0), 1.0)
        let peakHeight = (majorRidge * 128.0 + detailRidge * 26.0) * (0.14 + corridor * 1.18 + outerRange * 0.65)

        var h: Float = -28.0 + peakHeight
        if distValley < 24.0 {
            let riverT = min(max(1.0 - distValley / 24.0, 0.0), 1.0)
            h = h + (-29.5 - h) * (riverT * riverT * 0.88)
        }
        return h
    }

    private static func valleyCenterX(_ worldZ: Float) -> Float {
        sin(worldZ * 0.0052) * 34.0 + cos(worldZ * 0.0021) * 18.0
    }

    private static func hash2D(_ ix: Int32, _ iz: Int32) -> Float {
        var n = ix &* 374761393 &+ iz &* 668265263
        n = (n ^ (n >> 13)) &* 1274126177
        n = n ^ (n >> 16)
        return Float(n & 0x7fffffff) / 2147483647.0
    }

    private static func valueNoise2D(_ x: Float, _ z: Float) -> Float {
        let ix = Int32(floor(x))
        let iz = Int32(floor(z))
        let fx = x - Float(ix)
        let fz = z - Float(iz)
        let u = fx * fx * (3.0 - 2.0 * fx)
        let v = fz * fz * (3.0 - 2.0 * fz)

        let a = hash2D(ix, iz)
        let b = hash2D(ix &+ 1, iz)
        let c = hash2D(ix, iz &+ 1)
        let d = hash2D(ix &+ 1, iz &+ 1)

        let ab = a + (b - a) * u
        let cd = c + (d - c) * u
        return ab + (cd - ab) * v
    }

    private static func ridgedFBM(_ x: Float, _ z: Float) -> Float {
        var sum: Float = 0.0
        var amp: Float = 0.56
        var freq: Float = 1.0
        var weight: Float = 1.0

        for _ in 0..<4 {
            let n = valueNoise2D(x * freq, z * freq)
            var ridge = 1.0 - abs(n * 2.0 - 1.0)
            ridge = ridge * ridge * weight
            weight = min(max(ridge * 1.85, 0.2), 1.0)
            sum += ridge * amp
            freq *= 2.12
            amp *= 0.48
        }
        return sum
    }

    private func gridColumnX(_ ix: Int) -> Float {
        let u = (Float(ix) / Float(FlightConfig.terrainGridX - 1)) * 2.0 - 1.0
        let sign: Float = u < 0 ? -1.0 : 1.0
        let mag = abs(u)
        let shaped = mag + (mag * mag - mag) * 0.42
        return sign * shaped * (FlightConfig.terrainWidth * 0.5)
    }

    private func vertexColor(worldX: Float, worldZ: Float, y: Float, ny: Float) -> SIMD3<Float> {
        let vx = Self.valleyCenterX(worldZ)
        let distValley = abs(worldX - vx)

        if y < -27.2 && distValley < 22.0 {
            return SIMD3(0.14, 0.39, 0.51)
        }

        let nVar = Self.valueNoise2D(worldX * 0.045, worldZ * 0.045)
        let strata = Self.valueNoise2D(worldX * 0.14, worldZ * 0.14 + y * 0.08)
        let snowHeight = 14.0 + (nVar - 0.5) * 18.0
        let slopeSnow = min(max((ny - 0.56) / 0.26, 0.0), 1.0)
        let altSnow = min(max((y - snowHeight) / 28.0, 0.0), 1.0)
        let glacier = min(max((ny - 0.80) * 4.0, 0.0), 1.0) * min(max((y + 4.0) / 20.0, 0.0), 1.0)
        let snowFactor = min(max(altSnow * slopeSnow + glacier * 0.85, 0.0), 1.0)

        let valleyCol = SIMD3<Float>(0.21, 0.25, 0.26)
        let graniteCol = SIMD3<Float>(0.22 + strata * 0.14, 0.24 + strata * 0.14, 0.29 + strata * 0.15)
        let snowCol = SIMD3<Float>(0.92 + nVar * 0.06, 0.95 + nVar * 0.04, 0.98 + nVar * 0.02)

        let rockBlend = min(max((y + 24.0) / 26.0, 0.0), 1.0)
        let base = simd_mix(valleyCol, graniteCol, SIMD3(repeating: rockBlend))
        return simd_mix(base, snowCol, SIMD3(repeating: snowFactor))
    }

    private func buildChunkGeometry(baseWorldZ: Float) -> SCNGeometry {
        let gx = FlightConfig.terrainGridX
        let gz = FlightConfig.terrainGridZ
        let vCount = gx * gz
        let stepZ = FlightConfig.terrainChunkLength / Float(gz - 1)

        var vertices = [SCNVector3](repeating: SCNVector3Zero, count: vCount)
        var normals = [SCNVector3](repeating: SCNVector3(0, 1, 0), count: vCount)
        var colors = [SIMD3<Float>](repeating: SIMD3(0.5, 0.5, 0.5), count: vCount)
        var indices: [UInt32] = []
        indices.reserveCapacity((gx - 1) * (gz - 1) * 6)

        for iz in 0..<gz {
            let localZ = -Float(iz) * stepZ
            let worldZ = baseWorldZ + localZ
            for ix in 0..<gx {
                let idx = iz * gx + ix
                let x = gridColumnX(ix)
                let y = Self.sampleHeight(worldX: x, worldZ: worldZ)

                let hL = Self.sampleHeight(worldX: x - 3.5, worldZ: worldZ)
                let hR = Self.sampleHeight(worldX: x + 3.5, worldZ: worldZ)
                let hD = Self.sampleHeight(worldX: x, worldZ: worldZ - 3.5)
                let hU = Self.sampleHeight(worldX: x, worldZ: worldZ + 3.5)
                let n = simd_normalize(SIMD3<Float>(hL - hR, 7.0, hD - hU))

                vertices[idx] = SCNVector3(x, y, localZ)
                normals[idx] = SCNVector3(n.x, n.y, n.z)
                colors[idx] = vertexColor(worldX: x, worldZ: worldZ, y: y, ny: n.y)
            }
        }

        for iz in 0..<(gz - 1) {
            for ix in 0..<(gx - 1) {
                let a = UInt32(iz * gx + ix)
                let b = UInt32(iz * gx + ix + 1)
                let c = UInt32((iz + 1) * gx + ix)
                let d = UInt32((iz + 1) * gx + ix + 1)
                indices.append(contentsOf: [a, b, c, b, d, c])
            }
        }

        let vSource = SCNGeometrySource(vertices: vertices)
        let nSource = SCNGeometrySource(normals: normals)
        let colorData = colors.withUnsafeBufferPointer { Data(buffer: $0) }
        let cSource = SCNGeometrySource(
            data: colorData,
            semantic: .color,
            vectorCount: vCount,
            usesFloatComponents: true,
            componentsPerVector: 3,
            bytesPerComponent: MemoryLayout<Float>.size,
            dataOffset: 0,
            dataStride: MemoryLayout<SIMD3<Float>>.stride
        )

        let element = SCNGeometryElement(indices: indices, primitiveType: .triangles)
        let geometry = SCNGeometry(sources: [vSource, nSource, cSource], elements: [element])
        geometry.materials = [sharedMaterial]
        return geometry
    }
}
