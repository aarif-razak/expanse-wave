import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

struct CircleRecognizerTests {
    // MARK: - Full circle triggers undo

    @Test func fullCircleTriggersUndo() {
        let recognizer = CircleRecognizer()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            startTime: 0,
            duration: 1.0,
            steps: 40,
            degrees: 360,
            clockwise: true
        )

        var event: GestureEvent?
        for snapshot in snapshots {
            let output = recognizer.process(snapshot)
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .undo)
    }

    @Test func counterclockwiseCircleTriggersUndo() {
        let recognizer = CircleRecognizer()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 1.0,
            steps: 40,
            degrees: 360,
            clockwise: false
        )

        var event: GestureEvent?
        for snapshot in snapshots {
            let output = recognizer.process(snapshot)
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .undo)
    }

    // MARK: - Jittering still finger does not trigger

    @Test func jitteringStillFingerDoesNotTrigger() {
        let recognizer = CircleRecognizer()

        for i in 0..<30 {
            let time = 0.05 * Double(i)
            let jitter = 0.002 * sin(Double(i) * 0.5)
            let snapshot = TestHelpers.pointingHand(at: time, indexTipY: 0.63 + jitter)
            let output = recognizer.process(snapshot)
            #expect(output.event == nil)
        }
    }

    // MARK: - Up-and-down tapping does not count as circle

    @Test func upAndDownDoesNotTriggerCircle() {
        let recognizer = CircleRecognizer()

        for i in 0..<20 {
            let time = 0.05 * Double(i)
            let y: CGFloat = (i % 2 == 0) ? 0.60 : 0.68
            let snapshot = TestHelpers.pointingHand(at: time, indexTipY: y)
            let output = recognizer.process(snapshot)
            #expect(output.event == nil)
        }
    }

    // MARK: - One long spiral triggers at least once from standalone recognizer

    @Test func longSpiralTriggersAtLeastOnce() {
        let recognizer = CircleRecognizer()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 1.4,
            steps: 60,
            degrees: 720
        )

        var eventCount = 0
        for snapshot in snapshots {
            let output = recognizer.process(snapshot)
            if output.event?.command == .undo {
                eventCount += 1
            }
        }
        #expect(eventCount >= 1)
    }

    // MARK: - Too short duration does not trigger

    @Test func tooShortCircleDoesNotTrigger() {
        let recognizer = CircleRecognizer()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 0.3,
            steps: 15,
            degrees: 360
        )

        var event: GestureEvent?
        for snapshot in snapshots {
            let output = recognizer.process(snapshot)
            if output.event != nil { event = output.event }
        }
        #expect(event == nil)
    }

    // MARK: - Too slow circle times out

    @Test func tooSlowCircleDoesNotTrigger() {
        let recognizer = CircleRecognizer()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 2.0,
            steps: 40,
            degrees: 360
        )

        var event: GestureEvent?
        for snapshot in snapshots {
            let output = recognizer.process(snapshot)
            if output.event != nil { event = output.event }
        }
        #expect(event == nil)
    }
}
