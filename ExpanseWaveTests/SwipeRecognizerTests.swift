import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

struct SwipeRecognizerTests {
    // MARK: - Swipe left

    @Test func doubleSwipeLeftTriggersAlignLeft() {
        let recognizer = SwipeRecognizer()
        let dt = 0.03

        // First swipe left: hand moves from x=0.5 to x=0.3
        for i in 0..<5 {
            let x = 0.5 - 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: x))
        }

        // Brief pause
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.3, wristX: 0.3))

        // Return stroke right (should be ignored)
        for i in 0..<3 {
            let x = 0.3 + 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.35 + dt * Double(i), wristX: x))
        }

        // Brief pause
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.5, wristX: 0.45))

        // Second swipe left
        var event: GestureEvent?
        for i in 0..<5 {
            let x = 0.45 - 0.05 * Double(i)
            let output = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.55 + dt * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .alignLeft)
    }

    // MARK: - Swipe right

    @Test func doubleSwipeRightTriggersAlignRight() {
        let recognizer = SwipeRecognizer()
        let dt = 0.03

        // First swipe right
        for i in 0..<5 {
            let x = 0.3 + 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: x))
        }
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.3, wristX: 0.5))

        // Second swipe right
        var event: GestureEvent?
        for i in 0..<5 {
            let x = 0.4 + 0.05 * Double(i)
            let output = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.5 + dt * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .alignRight)
    }

    // MARK: - Return stroke ignored

    @Test func returnStrokeDoesNotTriggerOppositeDirection() {
        let recognizer = SwipeRecognizer()
        let dt = 0.03

        // Swipe left
        for i in 0..<5 {
            let x = 0.5 - 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: x))
        }
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.3, wristX: 0.3))

        // Return stroke right — should NOT trigger alignRight
        var event: GestureEvent?
        for i in 0..<5 {
            let x = 0.3 + 0.05 * Double(i)
            let output = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.35 + dt * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        #expect(event == nil)
    }

    // MARK: - Single swipe does not trigger

    @Test func singleSwipeDoesNotTrigger() {
        let recognizer = SwipeRecognizer()
        let dt = 0.03

        for i in 0..<5 {
            let x = 0.5 - 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: x))
        }

        // Wait — no second swipe
        var event: GestureEvent?
        for i in 0..<10 {
            let output = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.3 + 0.03 * Double(i), wristX: 0.3))
            if output.event != nil { event = output.event }
        }
        #expect(event == nil)
    }

    // MARK: - Requires open hand

    @Test func swipeWithPointingHandDoesNotTrigger() {
        let recognizer = SwipeRecognizer()
        let dt = 0.03

        // Use pointing hand instead of relaxed open hand
        for i in 0..<5 {
            let x = 0.5 - 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.pointingHand(at: dt * Double(i), wristX: x))
        }
        _ = recognizer.process(TestHelpers.pointingHand(at: 0.3, wristX: 0.3))
        for i in 0..<5 {
            let x = 0.4 - 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.pointingHand(at: 0.5 + dt * Double(i), wristX: x))
        }

        // Should not trigger since it's not a relaxed open hand
        let output = recognizer.process(TestHelpers.pointingHand(at: 0.8, wristX: 0.2))
        #expect(output.event == nil)
    }

    // MARK: - Progress

    @Test func showsProgressAfterFirstSwipe() {
        let recognizer = SwipeRecognizer()
        let dt = 0.03

        for i in 0..<5 {
            let x = 0.5 - 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: x))
        }

        let output = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.3, wristX: 0.3))
        #expect(output.progress?.command == .alignLeft)
        #expect(output.progress?.step == 1)
    }
}
