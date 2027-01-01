import SceneKit
import SwiftUI

struct SceneKitFlightView: UIViewRepresentable {
    let controller: FlightSceneController

    func makeUIView(context: Context) -> SCNView {
        let view = SCNView(frame: .zero)
        view.scene = controller.scene
        view.delegate = controller
        view.isPlaying = true
        view.loops = true
        view.preferredFramesPerSecond = 60
        view.antialiasingMode = .multisampling4X
        view.autoenablesDefaultLighting = false
        view.allowsCameraControl = false
        view.backgroundColor = .black
        return view
    }

    func updateUIView(_ uiView: SCNView, context: Context) {}
}

struct FlightRootView: View {
    @StateObject private var telemetry = HUDTelemetry()
    @State private var controller: FlightSceneController?

    var body: some View {
        ZStack {
            if let ctrl = controller {
                SceneKitFlightView(controller: ctrl)
                    .ignoresSafeArea()
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let sx = Float(max(-1, min(1, value.translation.width / 85.0)))
                                let sy = Float(max(-1, min(1, -value.translation.height / 85.0)))
                                ctrl.setTouchSteer(x: sx, y: sy)
                            }
                            .onEnded { _ in
                                ctrl.setTouchSteer(x: 0, y: 0)
                            }
                    )

                if telemetry.cloudMistAlpha > 0.02 {
                    Color.white
                        .opacity(telemetry.cloudMistAlpha)
                        .ignoresSafeArea()
                        .allowsHitTesting(false)
                }

                hudOverlay(ctrl: ctrl)

                if telemetry.state != .playing {
                    modalOverlay(ctrl: ctrl)
                }
            }
        }
        .onAppear {
            if controller == nil {
                controller = FlightSceneController(telemetry: telemetry)
            }
        }
    }

    @ViewBuilder
    private func hudOverlay(ctrl: FlightSceneController) -> some View {
        VStack {
            HStack(alignment: .top) {
                HStack(spacing: 6) {
                    Text(telemetry.phaseName)
                        .foregroundColor(.cyan)
                    Text("•")
                        .foregroundColor(.gray)
                    Text(telemetry.clockText)
                        .foregroundColor(.white)
                }
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.62))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.cyan.opacity(0.45), lineWidth: 1))
                .cornerRadius(6)

                Spacer()

                HStack(spacing: 8) {
                    Button(action: { ctrl.toggleTiltSteering() }) {
                        Text(telemetry.tiltSteeringEnabled ? "TILT ON" : "TILT OFF")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(telemetry.tiltSteeringEnabled ? .green : .gray)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.62))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.cyan.opacity(0.4), lineWidth: 1))
                            .cornerRadius(6)
                    }

                    Button(action: { ctrl.togglePause() }) {
                        Text("PAUSE")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(.cyan)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.black.opacity(0.62))
                            .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color.cyan.opacity(0.45), lineWidth: 1))
                            .cornerRadius(6)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)

            if telemetry.state == .playing && (telemetry.missileLockWarning || telemetry.terrainWarning) {
                let isMissile = telemetry.missileLockWarning
                Text(isMissile ? "HEAT-SEEKER LOCK • FLARE / INTERCEPT" : "TERRAIN • PULL UP")
                    .font(.system(size: 12, weight: .heavy, design: .monospaced))
                    .foregroundColor(isMissile ? Color(red: 1.0, green: 0.80, blue: 0.80) : Color(red: 1.0, green: 0.94, blue: 0.56))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background((isMissile ? Color.red : Color.orange).opacity(0.75))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(isMissile ? Color.red : Color.yellow, lineWidth: 1))
                    .cornerRadius(6)
                    .padding(.top, 6)
            }

            Spacer()

            HStack(alignment: .bottom) {
                VStack(spacing: 9) {
                    combatTapButton(title: "INTERCEPT", border: .cyan, ready: telemetry.interceptorReady) {
                        ctrl.fireAntiMissile()
                    }
                    combatTapButton(title: "FLARE", border: .green, ready: telemetry.flaresReady) {
                        ctrl.deployFlares()
                    }
                    throttleHoldButton(title: "BOOST", border: .orange, onPress: { ctrl.setThrottle(1) }, onRelease: { ctrl.setThrottle(0) })
                    throttleHoldButton(title: "BRAKE", border: .cyan, onPress: { ctrl.setThrottle(-1) }, onRelease: { ctrl.setThrottle(0) })
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 3) {
                    Text("AIRSPEED")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(.cyan)
                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text("\(telemetry.speedKmh)")
                            .font(.system(size: 32, weight: .heavy, design: .monospaced))
                            .foregroundColor(.white)
                        Text("KM/H")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(.gray)
                    }
                    HStack(spacing: 4) {
                        Text("ALT \(telemetry.altitudeMeters) M")
                            .foregroundColor(.gray)
                        if telemetry.boostActive {
                            Text("• BOOST")
                                .foregroundColor(.orange)
                        }
                    }
                    .font(.system(size: 11, weight: .bold, design: .monospaced))

                    Text(telemetry.flaresReady ? "FLARES READY" : "FLARES RELOADING")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(telemetry.flaresReady ? .green : .gray)
                    Text(telemetry.interceptorReady ? "ANTI-MISSILE READY" : "ANTI-MISSILE RELOADING")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(telemetry.interceptorReady ? .cyan : .gray)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.black.opacity(0.68))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.cyan.opacity(0.45), lineWidth: 1))
                .cornerRadius(8)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
    }

    private func combatTapButton(title: String, border: Color, ready: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                .foregroundColor(ready ? border : .gray)
                .frame(width: 92, height: 42)
                .background(Color.black.opacity(0.72))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke((ready ? border : .gray).opacity(0.8), lineWidth: 1))
                .cornerRadius(7)
        }
    }

    private func throttleHoldButton(title: String, border: Color, onPress: @escaping () -> Void, onRelease: @escaping () -> Void) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .heavy, design: .monospaced))
            .foregroundColor(border)
            .frame(width: 92, height: 42)
            .background(Color.black.opacity(0.72))
            .overlay(RoundedRectangle(cornerRadius: 7).stroke(border.opacity(0.8), lineWidth: 1))
            .cornerRadius(7)
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in onPress() }
                    .onEnded { _ in onRelease() }
            )
    }

    @ViewBuilder
    private func modalOverlay(ctrl: FlightSceneController) -> some View {
        ZStack {
            Color.black.opacity(0.52).ignoresSafeArea()
            VStack(spacing: 14) {
                Text(overlayTitle)
                    .font(.system(size: 24, weight: .heavy, design: .monospaced))
                    .foregroundColor(.cyan)
                Text(overlayDescription)
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(Color(white: 0.85))
                    .multilineTextAlignment(.center)
                Button(action: {
                    if telemetry.state == .paused {
                        ctrl.togglePause()
                    } else {
                        ctrl.launchSortie()
                    }
                }) {
                    Text(overlayButtonTitle)
                        .font(.system(size: 14, weight: .heavy, design: .monospaced))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(Color(red: 0.03, green: 0.57, blue: 0.70))
                        .cornerRadius(6)
                }
                Text("Drag Screen or Enable Tilt: Fly • Hold BOOST / BRAKE • Tap FLARE or INTERCEPT")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
            }
            .padding(24)
            .frame(maxWidth: 400)
            .background(Color(red: 0.03, green: 0.08, blue: 0.14).opacity(0.92))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cyan.opacity(0.55), lineWidth: 1))
            .cornerRadius(10)
            .padding(.horizontal, 20)
        }
    }

    private var overlayTitle: String {
        switch telemetry.state {
        case .paused:
            return "PAUSED"
        case .crashed:
            return telemetry.crashReason == .missile ? "HEAT-SEEKER IMPACT" : "TERRAIN IMPACT (CFIT)"
        default:
            return "JF-17 THUNDER"
        }
    }

    private var overlayDescription: String {
        switch telemetry.state {
        case .paused:
            return "Tap Resume to continue your Himalayan sortie."
        case .crashed:
            if telemetry.crashReason == .missile {
                return "A heat-seeking SAM locked onto your engine burner. Deploy FLARE decoys or fire INTERCEPT anti-missiles to survive."
            }
            return "Controlled flight into Himalayan terrain. Pull up on GPWS warnings and follow the canyon valley."
        default:
            return "Native iOS 3D flight across the Himalayas synced to your real-time local sky. Evade relentless heat-seeking SAMs using Flares and Anti-Missile Interceptors."
        }
    }

    private var overlayButtonTitle: String {
        switch telemetry.state {
        case .paused: return "RESUME"
        case .crashed: return "RELAUNCH"
        default: return "LAUNCH SORTIE"
        }
    }
}
