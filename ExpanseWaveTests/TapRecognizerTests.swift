import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

struct TapRecognizerTests {
    // MARK: - Double tap triggers move to monitor

    @Test func doubleTapTriggersMonitor() {
        let recognizer = TapRecognizer()

        // First upward tap: low -> high
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.60))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.64))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.68))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.09, indexTipY: 0.72))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.12, indexTipY: 0.72))

        // Drop back down (≥0.12 palm lengths)
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.25, indexTipY: 0.64))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.30, indexTipY: 0.60))

        // Second upward tap
        var event: GestureEvent?
        for snap in [
            TestHelpers.pointingHand(at: 0.40, indexTipY: 0.60),
            TestHelpers.pointingHand(at: 0.43, indexTipY: 0.64),
            TestHelpers.pointingHand(at: 0.46, indexTipY: 0.68),
            TestHelpers.pointingHand(at: 0.49, indexTipY: 0.72),
            TestHelpers.pointingHand(at: 0.52, indexTipY: 0.72),
        ] {
            if let e = recognizer.process(snap).event {
                event = e
            }
        }
        #expect(event?.command == .moveToMonitor)
    }

    // MARK: - Single tap does not trigger

    @Test func singleTapDoesNotTrigger() {
        let recognizer = TapRecognizer()

        _ = recognizer.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.60))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.64))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.68))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.09, indexTipY: 0.72))
        var event: GestureEvent?
        if let e = recognizer.process(TestHelpers.pointingHand(at: 0.12, indexTipY: 0.72)).event {
            event = e
        }

        #expect(event == nil)
    }

    // MARK: - Requires pointing hand

    @Test func tapsWithOpenHandDoNotTrigger() {
        let recognizer = TapRecognizer()

        // Using relaxed open hand instead of pointing — no wrist available for relative height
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

        _ = recognizer.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.60))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.64))
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.68))

        var progress: GestureProgress?
        for snap in [
            TestHelpers.pointingHand(at: 0.09, indexTipY: 0.72),
            TestHelpers.pointingHand(at: 0.12, indexTipY: 0.72),
        ] {
            let out = recognizer.process(snap)
            if out.progress != nil { progress = out.progress }
        }

        #expect(progress?.command == .moveToMonitor)
        #expect(progress?.step == 1)
    }
}
