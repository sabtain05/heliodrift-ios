import SceneKit
import SwiftUI

struct SceneKitFlightView: UIViewRepresentable {
    let controller: FlightSceneController

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
