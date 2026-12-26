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
            duration: 1.5,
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
            duration: 1.5,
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

    // MARK: - Single circle is enough (exception to do-it-twice rule)

    @Test func singleCircleIsSufficient() {
        let recognizer = CircleRecognizer()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 1.5,
            steps: 35,
            degrees: 340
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

        // Small jitter around a point — radius much smaller than minimum
        for i in 0..<30 {
            let time = 0.05 * Double(i)
            let jitter = 0.002 * sin(Double(i) * 0.5)
            let snapshot = TestHelpers.pointingHand(at: time, indexTipY: 0.43 + jitter)
            let output = recognizer.process(snapshot)
            #expect(output.event == nil)
        }
    }

    // MARK: - Up-and-down tapping does not count as circle

    @Test func upAndDownDoesNotTriggerCircle() {
        let recognizer = CircleRecognizer()

        // Simulate repeated up-down motion (no circular path)
        for i in 0..<20 {
            let time = 0.05 * Double(i)
            let y: CGFloat = (i % 2 == 0) ? 0.40 : 0.48
            let snapshot = TestHelpers.pointingHand(at: time, indexTipY: y)
            let output = recognizer.process(snapshot)
            #expect(output.event == nil)
        }
    }

    // MARK: - One long spiral undoes only once

    // The "one long spiral undoes only once" rule is enforced by the coordinator's
    // cooldown (rule 9), tested in GestureCoordinatorTests. The standalone recognizer
    // may fire more than once since it has no cooldown.
    @Test func longSpiralTriggersAtLeastOnce() {
        let recognizer = CircleRecognizer()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 1.8,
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

    // MARK: - Timeout

    @Test func circleTimesOutAfterTwoSeconds() {
        let recognizer = CircleRecognizer()
        // Very slow circle that takes more than 2 seconds
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 3.0,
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

    // MARK: - Progress

    @Test func showsArcProgress() {
        let recognizer = CircleRecognizer()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 1.0,
            steps: 20,
            degrees: 180
        )

        var lastProgress: GestureProgress?
        for snapshot in snapshots {
            let output = recognizer.process(snapshot)
            if output.progress != nil { lastProgress = output.progress }
        }
        #expect(lastProgress?.command == .undo)
        #expect(lastProgress != nil)
    }
}
