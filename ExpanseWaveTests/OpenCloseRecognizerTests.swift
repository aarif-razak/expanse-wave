import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

struct OpenCloseRecognizerTests {
    // MARK: - Expand (open-open)

    @Test func expandOnDoubleOpen() {
        let recognizer = OpenCloseRecognizer()
        let dt = 0.03

        // fist -> open -> fist -> open -> hold still
        var event: GestureEvent?
        event = recognizer.process(TestHelpers.fistHand(at: 0)).event
        #expect(event == nil)
        event = recognizer.process(TestHelpers.openHand(at: dt)).event
        #expect(event == nil)
        event = recognizer.process(TestHelpers.fistHand(at: dt * 2)).event
        #expect(event == nil)
        event = recognizer.process(TestHelpers.openHand(at: dt * 3)).event
        #expect(event == nil)

        // Hold still for 0.25s
        for i in 1...10 {
            event = recognizer.process(TestHelpers.openHand(at: dt * 3 + 0.025 * Double(i))).event
        }
        #expect(event?.command == .expand)
    }

    @Test func singleOpenDoesNotTrigger() {
        let recognizer = OpenCloseRecognizer()

        _ = recognizer.process(TestHelpers.fistHand(at: 0))
        _ = recognizer.process(TestHelpers.openHand(at: 0.03))

        // Hold still for 0.3s
        var event: GestureEvent?
        for i in 1...12 {
            event = recognizer.process(TestHelpers.openHand(at: 0.03 + 0.025 * Double(i))).event
        }
        #expect(event == nil)
    }

    // MARK: - Make Smaller (close-close)

    @Test func makeSmallerOnDoubleClose() {
        let recognizer = OpenCloseRecognizer()
        let dt = 0.03

        // open -> fist -> open -> fist -> hold still
        var event: GestureEvent?
        event = recognizer.process(TestHelpers.openHand(at: 0)).event
        #expect(event == nil)
        event = recognizer.process(TestHelpers.fistHand(at: dt)).event
        #expect(event == nil)
        event = recognizer.process(TestHelpers.openHand(at: dt * 2)).event
        #expect(event == nil)
        event = recognizer.process(TestHelpers.fistHand(at: dt * 3)).event
        #expect(event == nil)

        // Hold still for 0.25s
        for i in 1...10 {
            event = recognizer.process(TestHelpers.fistHand(at: dt * 3 + 0.025 * Double(i))).event
        }
        #expect(event?.command == .makeSmaller)
    }

    @Test func singleCloseDoesNotTrigger() {
        let recognizer = OpenCloseRecognizer()

        _ = recognizer.process(TestHelpers.openHand(at: 0))
        _ = recognizer.process(TestHelpers.fistHand(at: 0.03))

        var event: GestureEvent?
        for i in 1...12 {
            event = recognizer.process(TestHelpers.fistHand(at: 0.03 + 0.025 * Double(i))).event
        }
        #expect(event == nil)
    }

    // MARK: - Cross-contamination

    @Test func openOpenDoesNotTriggerMakeSmaller() {
        let recognizer = OpenCloseRecognizer()
        let dt = 0.03

        // fist -> open -> fist -> open -> hold open
        _ = recognizer.process(TestHelpers.fistHand(at: 0))
        _ = recognizer.process(TestHelpers.openHand(at: dt))
        _ = recognizer.process(TestHelpers.fistHand(at: dt * 2))
        _ = recognizer.process(TestHelpers.openHand(at: dt * 3))

        var event: GestureEvent?
        for i in 1...10 {
            event = recognizer.process(TestHelpers.openHand(at: dt * 3 + 0.025 * Double(i))).event
        }
        #expect(event?.command == .expand)
        #expect(event?.command != .makeSmaller)
    }

    @Test func closeCloseDoesNotTriggerExpand() {
        let recognizer = OpenCloseRecognizer()
        let dt = 0.03

        // open -> fist -> open -> fist -> hold fist
        _ = recognizer.process(TestHelpers.openHand(at: 0))
        _ = recognizer.process(TestHelpers.fistHand(at: dt))
        _ = recognizer.process(TestHelpers.openHand(at: dt * 2))
        _ = recognizer.process(TestHelpers.fistHand(at: dt * 3))

        var event: GestureEvent?
        for i in 1...10 {
            event = recognizer.process(TestHelpers.fistHand(at: dt * 3 + 0.025 * Double(i))).event
        }
        #expect(event?.command == .makeSmaller)
        #expect(event?.command != .expand)
    }

    // Moving-wrist rejection is handled by GestureCoordinator routing,
    // not by the recognizer itself.

    // MARK: - Progress feedback

    @Test func showsProgressDuringGesture() {
        let recognizer = OpenCloseRecognizer()

        _ = recognizer.process(TestHelpers.fistHand(at: 0))
        let output = recognizer.process(TestHelpers.openHand(at: 0.03))

        #expect(output.progress != nil)
        #expect(output.isActive)
    }

    // MARK: - Timeout

    @Test func transitionsOutsideWindowAreIgnored() {
        let recognizer = OpenCloseRecognizer()

        _ = recognizer.process(TestHelpers.fistHand(at: 0))
        _ = recognizer.process(TestHelpers.openHand(at: 0.03))
        // Second fist+open after the 1.5s window
        _ = recognizer.process(TestHelpers.fistHand(at: 2.0))
        _ = recognizer.process(TestHelpers.openHand(at: 2.03))

        var event: GestureEvent?
        for i in 1...10 {
            event = recognizer.process(TestHelpers.openHand(at: 2.03 + 0.025 * Double(i))).event
        }
        // Only one open in the window — should not trigger
        #expect(event == nil)
    }
}

// Helper to create a snapshot with a shifted wrist
extension HandSnapshot {
    func withWrist(x: CGFloat, y: CGFloat) -> HandSnapshot {
        var newLandmarks = landmarks
        newLandmarks[.wrist] = HandLandmark(position: CGPoint(x: x, y: y), confidence: 1.0)
        return HandSnapshot(landmarks: newLandmarks, timestamp: timestamp, aspectRatio: aspectRatio)
    }
}
