import UIKit

/// Tactile feedback engine for keyer presses, dash threshold ticks, and drill results.
final class HapticEngine {
    private let keyDownGenerator = UIImpactFeedbackGenerator(style: .medium)
    private let keyUpGenerator = UIImpactFeedbackGenerator(style: .light)
    private let thresholdGenerator = UIImpactFeedbackGenerator(style: .rigid)
    private let notificationGenerator = UINotificationFeedbackGenerator()

    init() {
        prepare()
    }

    func prepare() {
        keyDownGenerator.prepare()
        keyUpGenerator.prepare()
        thresholdGenerator.prepare()
        notificationGenerator.prepare()
    }

    func keyDown() {
        keyDownGenerator.impactOccurred(intensity: 0.85)
        keyDownGenerator.prepare()
    }

    func keyUp() {
        keyUpGenerator.impactOccurred(intensity: 0.45)
        keyUpGenerator.prepare()
    }

    func dashThresholdCrossed() {
        thresholdGenerator.impactOccurred(intensity: 0.65)
        thresholdGenerator.prepare()
    }

    func success() {
        notificationGenerator.notificationOccurred(.success)
        notificationGenerator.prepare()
    }

    func error() {
        notificationGenerator.notificationOccurred(.error)
        notificationGenerator.prepare()
    }
}
