import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

struct TapRecognizerTests {
    // MARK: - Double tap triggers move to monitor

    @Test func doubleTapTriggersMonitor() {
        let recognizer = TapRecognizer()

        // First upward flick
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.40))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.44))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.48))
        // Flick ends (finger stops moving up)
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.09, indexTipY: 0.48))

        // Drop back down
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.20, indexTipY: 0.42))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.25, indexTipY: 0.40))

        // Second upward flick
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.30, indexTipY: 0.40))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.33, indexTipY: 0.44))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.36, indexTipY: 0.48))
        // Flick ends
        let output = recognizer.process(TestHelpers.pointingHand(at: 0.39, indexTipY: 0.48))
        #expect(output.event?.command == .moveToMonitor)
    }

    // MARK: - Single tap does not trigger

    @Test func singleTapDoesNotTrigger() {
        let recognizer = TapRecognizer()

        _ = recognizer.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.40))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.44))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.48))
        let output = recognizer.process(TestHelpers.pointingHand(at: 0.09, indexTipY: 0.48))

        #expect(output.event == nil)
    }

    // MARK: - Mostly horizontal movement does not count as tap

    @Test func horizontalMovementDoesNotCountAsTap() {
        let recognizer = TapRecognizer()

        // Move mostly horizontally
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.0, wristX: 0.3, indexTipY: 0.40))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.03, wristX: 0.4, indexTipY: 0.41))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.06, wristX: 0.5, indexTipY: 0.42))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.09, wristX: 0.5, indexTipY: 0.42))

        _ = recognizer.process(TestHelpers.pointingHand(at: 0.20, wristX: 0.3, indexTipY: 0.40))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.23, wristX: 0.4, indexTipY: 0.41))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.26, wristX: 0.5, indexTipY: 0.42))
        let output = recognizer.process(TestHelpers.pointingHand(at: 0.29, wristX: 0.5, indexTipY: 0.42))
        #expect(output.event == nil)
    }

    // MARK: - Requires pointing hand

    @Test func tapsWithOpenHandDoNotTrigger() {
        let recognizer = TapRecognizer()

        // Using relaxed open hand instead of pointing
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.0, wristY: 0.30))
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.03, wristY: 0.34))
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.06, wristY: 0.38))
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.09, wristY: 0.38))

        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.20, wristY: 0.30))
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.23, wristY: 0.34))
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.26, wristY: 0.38))
        let output = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.29, wristY: 0.38))
        #expect(output.event == nil)
    }

    // MARK: - Progress

    @Test func showsProgressAfterFirstTap() {
        let recognizer = TapRecognizer()

        _ = recognizer.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.40))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.44))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.48))
        let output = recognizer.process(TestHelpers.pointingHand(at: 0.09, indexTipY: 0.48))

        #expect(output.progress?.command == .moveToMonitor)
        #expect(output.progress?.step == 1)
    }
}
