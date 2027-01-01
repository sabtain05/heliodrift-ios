import Foundation
import SceneKit
import UIKit

struct JF17Rig {
    let rootNode: SCNNode
    let flameOuterNode: SCNNode
    let flameCoreNode: SCNNode
    let portNavNode: SCNNode
    let stbdNavNode: SCNNode
    let tailStrobeNode: SCNNode
}

enum AircraftBuilder {
    static func buildJF17() -> JF17Rig {
        let root = SCNNode()

        let hullLight = material(UIColor(red: 0.53, green: 0.57, blue: 0.62, alpha: 1.0), metalness: 0.35, roughness: 0.48)
        let hullMid = material(UIColor(red: 0.38, green: 0.42, blue: 0.47, alpha: 1.0), metalness: 0.40, roughness: 0.52)
        let darkGrey = material(UIColor(red: 0.20, green: 0.24, blue: 0.29, alpha: 1.0), metalness: 0.45, roughness: 0.50)
        let canopyMat = material(UIColor(red: 0.08, green: 0.16, blue: 0.28, alpha: 0.92), metalness: 0.75, roughness: 0.15)
        let pafGreen = material(UIColor(red: 0.09, green: 0.38, blue: 0.22, alpha: 1.0), metalness: 0.15, roughness: 0.55)
        let podWhite = material(UIColor(red: 0.84, green: 0.88, blue: 0.93, alpha: 1.0), metalness: 0.25, roughness: 0.40)

        // Main fuselage & dorsal avionics spine
        addBox(to: root, size: (0.76, 0.44, 4.75), pos: (0, 0, 0), mat: hullLight)
        addBox(to: root, size: (0.34, 0.22, 2.70), pos: (0, 0.28, 0.28), mat: hullMid)

        // Pointed radome nose cone & pitot needle
        let nose = SCNCone(topRadius: 0.0, bottomRadius: 0.38, height: 1.72)
        nose.materials = [darkGrey]
        let noseNode = SCNNode(geometry: nose)
        noseNode.position = SCNVector3(0, 0, -3.20)
        noseNode.eulerAngles.x = -.pi * 0.5
        root.addChildNode(noseNode)
        addBox(to: root, size: (0.03, 0.03, 0.55), pos: (0, 0, -4.18), mat: hullLight)

        // Teardrop bubble canopy
        let canopy = SCNSphere(radius: 1.0)
        canopy.materials = [canopyMat]
        let canopyNode = SCNNode(geometry: canopy)
        canopyNode.scale = SCNVector3(0.30, 0.26, 0.98)
        canopyNode.position = SCNVector3(0, 0.30, -1.12)
        root.addChildNode(canopyNode)

        // DSI side air intakes & LERX strakes
        addBox(to: root, size: (0.30, 0.32, 1.75), pos: (-0.48, -0.02, -0.52), mat: hullMid)
        addBox(to: root, size: (0.30, 0.32, 1.75), pos: (0.48, -0.02, -0.52), mat: hullMid)

        // Cropped-delta main wings (inner + outer sweep)
        addBox(to: root, size: (3.15, 0.08, 1.95), pos: (0, -0.04, 0.35), mat: hullLight)
        addBox(to: root, size: (5.15, 0.065, 1.02), pos: (0, -0.04, 0.88), mat: hullLight)

        // Centerline drop tank & twin ventral stability strakes
        let tank = SCNSphere(radius: 1.0)
        tank.materials = [hullMid]
        let tankNode = SCNNode(geometry: tank)
        tankNode.scale = SCNVector3(0.18, 0.16, 1.15)
        tankNode.position = SCNVector3(0, -0.30, 0.15)
        root.addChildNode(tankNode)
        addBox(to: root, size: (0.05, 0.24, 0.82), pos: (-0.34, -0.24, 1.55), mat: darkGrey)
        addBox(to: root, size: (0.05, 0.24, 0.82), pos: (0.34, -0.24, 1.55), mat: darkGrey)

        // Wingtip missile rails & twin underwing anti-missile pods
        addBox(to: root, size: (0.10, 0.10, 1.65), pos: (-2.60, -0.03, 0.78), mat: darkGrey)
        addBox(to: root, size: (0.10, 0.10, 1.65), pos: (2.60, -0.03, 0.78), mat: darkGrey)
        addBox(to: root, size: (0.14, 0.14, 1.65), pos: (-1.45, -0.22, 0.45), mat: podWhite)
        addBox(to: root, size: (0.14, 0.14, 1.65), pos: (1.45, -0.22, 0.45), mat: podWhite)

        // Horizontal stabilators & vertical tail fin with PAF crest stripe
        addBox(to: root, size: (2.75, 0.06, 0.82), pos: (0, -0.02, 2.06), mat: hullMid)
        addBox(to: root, size: (0.09, 1.38, 1.28), pos: (0, 0.80, 1.72), mat: hullMid)
        addBox(to: root, size: (0.105, 0.28, 0.44), pos: (0, 1.08, 1.78), mat: pafGreen)

        // RD-93 exhaust nozzle
        let nozzle = SCNCone(topRadius: 0.24, bottomRadius: 0.34, height: 0.42)
        nozzle.materials = [darkGrey]
        let nozzleNode = SCNNode(geometry: nozzle)
        nozzleNode.position = SCNVector3(0, 0, 2.38)
        nozzleNode.eulerAngles.x = .pi * 0.5
        root.addChildNode(nozzleNode)

        // Afterburner exhaust plumes
        let outerCone = SCNCone(topRadius: 0.0, bottomRadius: 0.26, height: 1.0)
        let outerMat = emissiveMaterial(UIColor(red: 0.36, green: 0.74, blue: 1.0, alpha: 0.82))
        outerCone.materials = [outerMat]
        let flameOuter = SCNNode(geometry: outerCone)
        flameOuter.position = SCNVector3(0, 0, 3.0)
        flameOuter.eulerAngles.x = .pi * 0.5
        root.addChildNode(flameOuter)

        let coreCone = SCNCone(topRadius: 0.0, bottomRadius: 0.13, height: 0.65)
        let coreMat = emissiveMaterial(UIColor(red: 1.0, green: 0.96, blue: 0.82, alpha: 0.95))
        coreCone.materials = [coreMat]
        let flameCore = SCNNode(geometry: coreCone)
        flameCore.position = SCNVector3(0, 0, 2.85)
        flameCore.eulerAngles.x = .pi * 0.5
        flameCore.isHidden = true
        root.addChildNode(flameCore)

        // Compact dusk/night aviation navigation lights
        let portNav = makeLightSphere(radius: 0.075, color: UIColor(red: 1.0, green: 0.20, blue: 0.20, alpha: 1.0))
        portNav.position = SCNVector3(-2.62, -0.02, 0.82)
        root.addChildNode(portNav)

        let stbdNav = makeLightSphere(radius: 0.075, color: UIColor(red: 0.20, green: 1.0, blue: 0.46, alpha: 1.0))
        stbdNav.position = SCNVector3(2.62, -0.02, 0.82)
        root.addChildNode(stbdNav)

        let tailStrobe = makeLightSphere(radius: 0.068, color: UIColor(red: 0.96, green: 0.98, blue: 1.0, alpha: 1.0))
        tailStrobe.position = SCNVector3(0.0, 1.50, 1.92)
        root.addChildNode(tailStrobe)

        return JF17Rig(
            rootNode: root,
            flameOuterNode: flameOuter,
            flameCoreNode: flameCore,
            portNavNode: portNav,
            stbdNavNode: stbdNav,
            tailStrobeNode: tailStrobe
        )
    }

    static func buildSamMissileNode() -> SCNNode {
        let root = SCNNode()
        let bodyMat = material(UIColor(red: 0.85, green: 0.87, blue: 0.90, alpha: 1.0), metalness: 0.2, roughness: 0.45)
        let noseMat = material(UIColor(red: 0.74, green: 0.16, blue: 0.16, alpha: 1.0), metalness: 0.2, roughness: 0.4)
        let finMat = material(UIColor(red: 0.25, green: 0.28, blue: 0.33, alpha: 1.0), metalness: 0.4, roughness: 0.5)

        addBox(to: root, size: (0.32, 0.32, 3.80), pos: (0, 0, 0), mat: bodyMat)
        let nose = SCNCone(topRadius: 0.0, bottomRadius: 0.24, height: 0.95)
        nose.materials = [noseMat]
        let noseNode = SCNNode(geometry: nose)
        noseNode.position = SCNVector3(0, 0, 2.35)
        noseNode.eulerAngles.x = .pi * 0.5
        root.addChildNode(noseNode)

        addBox(to: root, size: (1.15, 0.06, 0.65), pos: (0, 0, -1.45), mat: finMat)
        addBox(to: root, size: (0.06, 1.15, 0.65), pos: (0, 0, -1.45), mat: finMat)

        let motor = makeLightSphere(radius: 0.58, color: UIColor(red: 1.0, green: 0.58, blue: 0.14, alpha: 0.95))
        motor.position = SCNVector3(0, 0, -2.15)
        root.addChildNode(motor)
        return root
    }

    static func buildCounterMissileNode() -> SCNNode {
        let root = SCNNode()
        let bodyMat = material(UIColor(red: 0.91, green: 0.94, blue: 0.97, alpha: 1.0), metalness: 0.25, roughness: 0.35)
        let noseMat = emissiveMaterial(UIColor(red: 0.13, green: 0.83, blue: 0.93, alpha: 1.0))

        addBox(to: root, size: (0.22, 0.22, 2.60), pos: (0, 0, 0), mat: bodyMat)
        let nose = SCNCone(topRadius: 0.0, bottomRadius: 0.16, height: 0.68)
        nose.materials = [noseMat]
        let noseNode = SCNNode(geometry: nose)
        noseNode.position = SCNVector3(0, 0, 1.65)
        noseNode.eulerAngles.x = .pi * 0.5
        root.addChildNode(noseNode)

        let plume = makeLightSphere(radius: 0.42, color: UIColor(red: 0.22, green: 0.74, blue: 0.97, alpha: 0.95))
        plume.position = SCNVector3(0, 0, -1.45)
        root.addChildNode(plume)
        return root
    }

    static func buildFlareNode() -> SCNNode {
        let root = SCNNode()
        let halo = makeLightSphere(radius: 0.68, color: UIColor(red: 1.0, green: 0.66, blue: 0.18, alpha: 0.72))
        let core = makeLightSphere(radius: 0.32, color: UIColor(red: 1.0, green: 0.98, blue: 0.88, alpha: 1.0))
        root.addChildNode(halo)
        root.addChildNode(core)
        return root
    }

    private static func addBox(to parent: SCNNode, size: (CGFloat, CGFloat, CGFloat), pos: (Float, Float, Float), mat: SCNMaterial) {
        let box = SCNBox(width: size.0, height: size.1, length: size.2, chamferRadius: 0.02)
        box.materials = [mat]
        let node = SCNNode(geometry: box)
        node.position = SCNVector3(pos.0, pos.1, pos.2)
        parent.addChildNode(node)
    }

    private static func material(_ color: UIColor, metalness: CGFloat, roughness: CGFloat) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .physicallyBased
        m.diffuse.contents = color
        m.metalness.contents = metalness
        m.roughness.contents = roughness
        return m
    }

    private static func emissiveMaterial(_ color: UIColor) -> SCNMaterial {
        let m = SCNMaterial()
        m.lightingModel = .constant
        m.diffuse.contents = color
        m.emission.contents = color
        m.writesToDepthBuffer = false
        return m
    }

    private static func makeLightSphere(radius: CGFloat, color: UIColor) -> SCNNode {
        let s = SCNSphere(radius: radius)
        s.materials = [emissiveMaterial(color)]
        return SCNNode(geometry: s)
    }
}
