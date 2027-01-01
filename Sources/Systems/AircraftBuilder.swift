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
