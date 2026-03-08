import UIKit
import CoreHaptics

/// Provides haptic / vibration feedback.
enum HapticService {

    // MARK: - Public API

    /// Plays a strong haptic pattern that mimics a phone vibration buzz.
    static func triggerVibration() {
        if CHHapticEngine.capabilitiesForHardware().supportsHaptics {
            playCustomHaptic()
        } else {
            // Fallback: system notification vibration
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        }
    }

    // MARK: - Private

    private static func playCustomHaptic() {
        guard let engine = try? CHHapticEngine() else {
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
            return
        }

        do {
            try engine.start()

            // Three strong bursts — feels like a phone call vibration
            var events: [CHHapticEvent] = []
            let times: [TimeInterval] = [0.0, 0.35, 0.70]
            for t in times {
                let intensity = CHHapticEventParameter(parameterID: .hapticIntensity, value: 1.0)
                let sharpness = CHHapticEventParameter(parameterID: .hapticSharpness, value: 0.5)
                let event = CHHapticEvent(
                    eventType: .hapticContinuous,
                    parameters: [intensity, sharpness],
                    relativeTime: t,
                    duration: 0.25
                )
                events.append(event)
            }

            let pattern = try CHHapticPattern(events: events, parameters: [])
            let player  = try engine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)

        } catch {
            print("Haptic error: \(error.localizedDescription)")
            AudioServicesPlaySystemSound(kSystemSoundID_Vibrate)
        }
    }
}

// AudioServices import
import AudioToolbox
