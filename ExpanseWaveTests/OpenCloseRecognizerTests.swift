import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

struct OpenCloseRecognizerTests {
    // MARK: - Expand (open-open)

    @Test func expandOnDoubleOpen() {
        let recognizer = OpenCloseRecognizer()
        let dt = 0.03

        // fist (baseline) -> open (1st) -> fist -> open (2nd) -> hold
        _ = recognizer.process(TestHelpers.fistHand(at: 0))
        _ = recognizer.process(TestHelpers.openHand(at: dt))
        _ = recognizer.process(TestHelpers.fistHand(at: dt * 2))
        _ = recognizer.process(TestHelpers.openHand(at: dt * 3))

        var event: GestureEvent?
        for i in 1...10 {
            if let e = recognizer.process(TestHelpers.openHand(at: dt * 3 + 0.025 * Double(i))).event {
                event = e
            }
        }
        #expect(event?.command == .expand)
    }

    @Test func singleOpenDoesNotTrigger() {
        let recognizer = OpenCloseRecognizer()

        _ = recognizer.process(TestHelpers.fistHand(at: 0))
        _ = recognizer.process(TestHelpers.openHand(at: 0.03))

        var event: GestureEvent?
        for i in 1...12 {
            if let e = recognizer.process(TestHelpers.openHand(at: 0.03 + 0.025 * Double(i))).event {
                event = e
            }
        }
        #expect(event == nil)
    }

    // MARK: - Make Smaller

    @Test func makeSmallerOnFastCloseAndHold() {
        let recognizer = OpenCloseRecognizer()

        // Start open (openness ≥ 1.0)
        _ = recognizer.process(TestHelpers.openHand(at: 0))
        // Close fast (within 0.4s, openness ≤ 0.65)
        _ = recognizer.process(TestHelpers.fistHand(at: 0.2))

        // Hold closed for 0.6s
        var event: GestureEvent?
        for i in 1...25 {
            if let e = recognizer.process(TestHelpers.fistHand(at: 0.2 + 0.025 * Double(i))).event {
                event = e
            }
        }
        #expect(event?.command == .makeSmaller)
    }

    @Test func fastCloseButQuickReopenDoesNotMakeSmaller() {
        let recognizer = OpenCloseRecognizer()

        // Open -> close fast -> reopen quickly (before 0.6s hold)
        _ = recognizer.process(TestHelpers.openHand(at: 0))
        _ = recognizer.process(TestHelpers.fistHand(at: 0.2))
        _ = recognizer.process(TestHelpers.openHand(at: 0.4))

        var event: GestureEvent?
        for i in 1...10 {
            if let e = recognizer.process(TestHelpers.openHand(at: 0.4 + 0.025 * Double(i))).event {
                event = e
            }
        }
        #expect(event?.command != .makeSmaller)
    }

    // MARK: - Cross-contamination

    @Test func openOpenDoesNotTriggerMakeSmaller() {
        let recognizer = OpenCloseRecognizer()
        let dt = 0.03

        _ = recognizer.process(TestHelpers.fistHand(at: 0))
        _ = recognizer.process(TestHelpers.openHand(at: dt))
        _ = recognizer.process(TestHelpers.fistHand(at: dt * 2))
        _ = recognizer.process(TestHelpers.openHand(at: dt * 3))

        var event: GestureEvent?
        for i in 1...10 {
            if let e = recognizer.process(TestHelpers.openHand(at: dt * 3 + 0.025 * Double(i))).event {
                event = e
            }
        }
        #expect(event?.command == .expand)
        #expect(event?.command != .makeSmaller)
    }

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
        // Second open after the 1.5s expand window
        _ = recognizer.process(TestHelpers.fistHand(at: 2.0))
        _ = recognizer.process(TestHelpers.openHand(at: 2.03))

        var event: GestureEvent?
        for i in 1...10 {
            if let e = recognizer.process(TestHelpers.openHand(at: 2.03 + 0.025 * Double(i))).event {
                event = e
            }
        }
        #expect(event == nil)
    }
}
