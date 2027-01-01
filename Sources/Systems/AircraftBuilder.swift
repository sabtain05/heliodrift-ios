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
