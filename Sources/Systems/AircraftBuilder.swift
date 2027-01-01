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
