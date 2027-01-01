import AVFoundation
import Foundation

final class FlightAudioEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
    private let lock = NSLock()

    // Shared synthesis parameters
    private var masterFade: Float = 0.0
