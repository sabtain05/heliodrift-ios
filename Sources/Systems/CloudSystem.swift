import Foundation
import SceneKit
import UIKit
import simd

final class CloudSystem {
    private struct Cluster {
        let node: SCNNode
        var position: SIMD3<Float>
        var drift: SIMD3<Float>
        var radius: Float
        var layer: Int
    }

    let rootNode = SCNNode()
    private var clusters: [Cluster] = []
    private let puffTexture: UIImage
    private let cloudMaterial: SCNMaterial

    init() {
        self.puffTexture = Self.generateBillowyPuffImage(size: 128)
        let mat = SCNMaterial()
        mat.diffuse.contents = puffTexture
        mat.lightingModel = .constant
        mat.writesToDepthBuffer = false
        mat.isDoubleSided = true
        mat.blendMode = .alpha
        self.cloudMaterial = mat

        for i in 0..<FlightConfig.maxCloudClusters {
            let layer = i % 3
            let cluster = createCluster(z: -Float.random(in: 20...640), layer: layer)
            rootNode.addChildNode(cluster.node)
            clusters.append(cluster)
        }
    }

    func update(moveZ: Float, dt: Float, playerPos: SIMD3<Float>, tod: TimeOfDayState) -> Float {
        cloudMaterial.multiply.contents = UIColor(
            red: CGFloat(tod.cloudLitColor.x),
            green: CGFloat(tod.cloudLitColor.y),
            blue: CGFloat(tod.cloudLitColor.z),
            alpha: 0.78
        )

        var maxImmersion: Float = 0.0
        for i in 0..<clusters.count {
            let speedScale: Float = clusters[i].layer == 0 ? 0.96 : (clusters[i].layer == 1 ? 0.90 : 0.72)
            clusters[i].position.z += moveZ * speedScale + clusters[i].drift.z * dt
            clusters[i].position.x += clusters[i].drift.x * dt
            clusters[i].position.y += clusters[i].drift.y * dt

            if clusters[i].position.z > 85.0 {
                resetCluster(&clusters[i], z: -Float.random(in: 560...680))
            }

            clusters[i].node.position = SCNVector3(
                clusters[i].position.x,
                clusters[i].position.y,
                clusters[i].position.z
            )

            let dist = simd_distance(playerPos, clusters[i].position)
            if dist < clusters[i].radius * 1.15 {
                let imm = min(max(1.0 - dist / (clusters[i].radius * 1.15), 0.0), 1.0)
                if imm > maxImmersion { maxImmersion = imm }
            }
        }
        return maxImmersion
    }

    private func createCluster(z: Float, layer: Int) -> Cluster {
        let holder = SCNNode()
        var cluster = Cluster(node: holder, position: .zero, drift: .zero, radius: 22.0, layer: layer)
        resetCluster(&cluster, z: z)

        let baseRadius = cluster.radius / 1.45
        for p in 0..<FlightConfig.puffsPerCluster {
            let angle = (Float(p) / Float(FlightConfig.puffsPerCluster)) * 2.0 * .pi + Float.random(in: -0.35...0.35)
            let spread = p == 0 ? 0.0 : Float.random(in: 0.45...1.15) * baseRadius
            let puffSize = CGFloat(baseRadius * Float.random(in: 1.45...2.35))

            let plane = SCNPlane(width: puffSize, height: puffSize)
            plane.materials = [cloudMaterial]
            let puffNode = SCNNode(geometry: plane)
            puffNode.position = SCNVector3(
                cos(angle) * spread * 1.35,
                Float.random(in: -0.22...0.38) * baseRadius * 0.5,
                sin(angle) * spread * 0.85
            )
            let billboard = SCNBillboardConstraint()
            billboard.freeAxes = .all
            puffNode.constraints = [billboard]
            holder.addChildNode(puffNode)
        }

        holder.position = SCNVector3(cluster.position.x, cluster.position.y, cluster.position.z)
        return cluster
    }

    private func resetCluster(_ c: inout Cluster, z: Float) {
        var x = Float.random(in: -250...250)
        var y: Float = 26.0
        var baseRadius: Float = 20.0

        if c.layer == 0 {
            y = Float.random(in: -10...12)
            baseRadius = Float.random(in: 22...34)
        } else if c.layer == 1 {
            x = Float.random(in: -150...150)
            y = Float.random(in: 18...56)
            baseRadius = Float.random(in: 16...26)
        } else {
            y = Float.random(in: 68...112)
            baseRadius = Float.random(in: 26...42)
        }

        c.position = SIMD3(x, y, z)
        c.drift = SIMD3(Float.random(in: -3.0...3.0), Float.random(in: -0.2...0.2), Float.random(in: -1.2...1.2))
        c.radius = baseRadius * 1.45
    }

    private static func generateBillowyPuffImage(size: Int) -> UIImage {
        var pixels = [UInt8](repeating: 0, count: size * size * 4)
        for y in 0..<size {
            let ny = (Float(y) / Float(size - 1)) * 2.0 - 1.0
            for x in 0..<size {
                let nx = (Float(x) / Float(size - 1)) * 2.0 - 1.0
                let dist = sqrt(nx * nx + ny * ny)
                let radial = min(max(1.0 - dist, 0.0), 1.0)
                let wave = 0.5 + 0.25 * sin(nx * 4.5 + ny * 3.1) + 0.25 * cos(nx * 7.2 - ny * 5.8)
                let billow = min(max(radial * 1.15 + (wave - 0.5) * 0.35, 0.0), 1.0)
                let alpha = billow * billow * min(max((1.0 - dist) * 2.3, 0.0), 1.0)
                let shade = min(max(0.66 - ny * 0.24 + wave * 0.14, 0.0), 1.0)

                let idx = (y * size + x) * 4
                let s = UInt8(shade * 255.0)
                pixels[idx + 0] = s
                pixels[idx + 1] = s
                pixels[idx + 2] = s
                pixels[idx + 3] = UInt8(min(max(alpha, 0.0), 1.0) * 215.0)
            }
        }

        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bitmapInfo = CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue)
        guard let provider = CGDataProvider(data: Data(pixels) as CFData),
              let cgImage = CGImage(
                width: size,
                height: size,
                bitsPerComponent: 8,
                bitsPerPixel: 32,
                bytesPerRow: size * 4,
                space: colorSpace,
                bitmapInfo: bitmapInfo,
                provider: provider,
                decode: nil,
                shouldInterpolate: true,
                intent: .defaultIntent
              ) else {
            return UIImage()
        }
        return UIImage(cgImage: cgImage)
    }
}
