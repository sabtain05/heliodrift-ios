import AVFoundation
import Foundation

final class FlightAudioEngine {
    private let engine = AVAudioEngine()
    private var sourceNode: AVAudioSourceNode?
