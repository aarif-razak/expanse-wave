import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

struct GestureCoordinatorTests {
    // MARK: - Cooldown

    @Test func cooldownPreventsImmediateSecondCommand() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        // Trigger an expand: fist -> open -> fist -> open -> hold
        _ = coordinator.process(TestHelpers.fistHand(at: 0))
        _ = coordinator.process(TestHelpers.openHand(at: dt))
        _ = coordinator.process(TestHelpers.fistHand(at: dt * 2))
        _ = coordinator.process(TestHelpers.openHand(at: dt * 3))
        var event: GestureEvent?
        for i in 1...10 {
            let output = coordinator.process(TestHelpers.openHand(at: dt * 3 + 0.025 * Double(i)))
            if output.event != nil { event = output.event }
        }
        guard let expandEvent = event else {
            #expect(Bool(false), "Expected expand event but got nil")
            return
        }
        #expect(expandEvent.command == .expand)

        let expandTime = expandEvent.timestamp

        // Immediately try another expand — should be blocked by cooldown
        _ = coordinator.process(TestHelpers.fistHand(at: expandTime + 0.1))
        _ = coordinator.process(TestHelpers.openHand(at: expandTime + 0.13))
        _ = coordinator.process(TestHelpers.fistHand(at: expandTime + 0.16))
        _ = coordinator.process(TestHelpers.openHand(at: expandTime + 0.19))

        var secondEvent: GestureEvent?
        for i in 1...10 {
            let output = coordinator.process(TestHelpers.openHand(at: expandTime + 0.19 + 0.025 * Double(i)))
            if output.event != nil { secondEvent = output.event }
        }
        #expect(secondEvent == nil)
    }

    // MARK: - Circle/spiral does not trigger taps

    @Test func circleDoesNotTriggerTaps() {
        let coordinator = GestureCoordinator()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 1.5,
            steps: 40,
            degrees: 360
        )

        var events: [GestureCommand] = []
        for snapshot in snapshots {
            let output = coordinator.process(snapshot)
            if let event = output.event { events.append(event.command) }
        }

        #expect(!events.contains(.moveToMonitor))
        #expect(events.contains(.undo))
    }

    // MARK: - Taps do not trigger open/close

    @Test func tapsDoNotTriggerOpenClose() {
        let coordinator = GestureCoordinator()

        // Simulate taps with pointing hand
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.40))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.44))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.48))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.09, indexTipY: 0.48))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.20, indexTipY: 0.42))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.25, indexTipY: 0.40))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.30, indexTipY: 0.40))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.33, indexTipY: 0.44))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.36, indexTipY: 0.48))
        let output = coordinator.process(TestHelpers.pointingHand(at: 0.39, indexTipY: 0.48))

        if let event = output.event {
            #expect(event.command != .expand)
            #expect(event.command != .makeSmaller)
        }
    }

    // MARK: - Relaxed open hand recognition

    @Test func relaxedOpenHandDetected() {
        let snapshot = TestHelpers.relaxedOpenHand(at: 0)
        #expect(HandAnalysis.isRelaxedOpenHand(snapshot))
    }

    @Test func pointingHandIsNotOpenHand() {
        let snapshot = TestHelpers.pointingHand(at: 0)
        #expect(!HandAnalysis.isRelaxedOpenHand(snapshot))
    }

    // MARK: - Mutual exclusion

    @Test func onlyOneGestureActiveAtATime() {
        let coordinator = GestureCoordinator()

        // Start an open/close sequence
        _ = coordinator.process(TestHelpers.fistHand(at: 0))
        _ = coordinator.process(TestHelpers.openHand(at: 0.03))

        // Mid-gesture, try feeding more data — open/close should own it
        let output = coordinator.process(TestHelpers.fistHand(at: 0.06))
        if let progress = output.progress {
            #expect(progress.command == .expand || progress.command == .makeSmaller)
        }
    }

    // MARK: - Open/close does not trigger from tapping motion

    @Test func openCloseDoesNotTriggerFromPointing() {
        // Pointing hand (index only) should not trigger expand or make-smaller
        let coordinator = GestureCoordinator()

        _ = coordinator.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.40))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.44))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.40))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.09, indexTipY: 0.44))

        var event: GestureEvent?
        for i in 1...10 {
            let output = coordinator.process(TestHelpers.pointingHand(at: 0.09 + 0.025 * Double(i), indexTipY: 0.44))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command != .expand)
        #expect(event?.command != .makeSmaller)
    }

    // MARK: - No hand produces no event or progress

    @Test func noHandProducesNothing() {
        let coordinator = GestureCoordinator()

        let empty = HandSnapshot(landmarks: [:], timestamp: 0.0, aspectRatio: 16.0 / 9.0)
        let output = coordinator.process(empty)
        #expect(output.event == nil)
        #expect(output.progress == nil)
    }

    @Test func handDisappearingResetsState() {
        let coordinator = GestureCoordinator()

        // Start an open/close sequence
        _ = coordinator.process(TestHelpers.fistHand(at: 0))
        _ = coordinator.process(TestHelpers.openHand(at: 0.03))

        // Hand disappears (empty snapshot) for longer than dropout tolerance
        let empty = HandSnapshot(landmarks: [:], timestamp: 0.3, aspectRatio: 16.0 / 9.0)
        let output = coordinator.process(empty)
        #expect(output.event == nil)
        #expect(output.progress == nil)
    }

    // MARK: - Long spiral undoes only once through coordinator

    @Test func longSpiralUndoesOnlyOnceThroughCoordinator() {
        let coordinator = GestureCoordinator()
        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            duration: 1.8,
            steps: 60,
            degrees: 720
        )

        var undoCount = 0
        for snapshot in snapshots {
            let output = coordinator.process(snapshot)
            if output.event?.command == .undo { undoCount += 1 }
        }
        #expect(undoCount == 1)
    }

    // MARK: - Dropout tolerance (rule 10)

    @Test func shortDropoutDoesNotLoseProgress() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        // Start open/close: fist -> open
        _ = coordinator.process(TestHelpers.fistHand(at: 0))
        _ = coordinator.process(TestHelpers.openHand(at: dt))

        // Hand disappears for 0.1s (within 0.2s tolerance)
        let empty = HandSnapshot(landmarks: [:], timestamp: dt + 0.1, aspectRatio: 16.0 / 9.0)
        _ = coordinator.process(empty)

        // Hand comes back — continue the gesture: fist -> open -> hold
        _ = coordinator.process(TestHelpers.fistHand(at: dt + 0.15))
        _ = coordinator.process(TestHelpers.openHand(at: dt + 0.18))

        var event: GestureEvent?
        for i in 1...10 {
            let output = coordinator.process(TestHelpers.openHand(at: dt + 0.18 + 0.025 * Double(i)))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .expand)
    }

    // MARK: - Mirroring: right hand and right swipe map to right side

    @Test func rightSwipeMapsToRightSide() {
        // In the mirrored camera frame, the user's right hand is on the right side (higher x).
        // A swipe to the user's right means increasing x in the mirrored frame.
        // This should produce alignRight.
        let recognizer = SwipeRecognizer()
        let dt = 0.03

        // Hand starts on the right side of the frame (high x, as a right hand would be)
        // First swipe right (increasing x)
        for i in 0..<5 {
            let x = 0.6 + 0.05 * Double(i)
            _ = recognizer.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: x))
        }
        _ = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.3, wristX: 0.8))

        // Second swipe right
        var event: GestureEvent?
        for i in 0..<5 {
            let x = 0.65 + 0.05 * Double(i)
            let output = recognizer.process(TestHelpers.relaxedOpenHand(at: 0.5 + dt * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .alignRight)
    }

    // MARK: - Realistic swipe through coordinator

    @Test func realisticSwipeLeftThroughCoordinator() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        // Start: relaxed open hand held still for a few frames
        for i in 0..<3 {
            _ = coordinator.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: 0.5))
        }

        // First swipe left: hand moves from x=0.5 to x=0.3
        for i in 0..<5 {
            let x = 0.5 - 0.05 * Double(i)
            _ = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.1 + dt * Double(i), wristX: x))
        }

        // Brief pause after first swipe
        _ = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.3, wristX: 0.3))

        // Return stroke right (should be ignored)
        for i in 0..<3 {
            let x = 0.3 + 0.05 * Double(i)
            _ = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.35 + dt * Double(i), wristX: x))
        }

        // Brief pause
        _ = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.5, wristX: 0.45))

        // Second swipe left
        var event: GestureEvent?
        for i in 0..<5 {
            let x = 0.45 - 0.05 * Double(i)
            let output = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.55 + dt * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .alignLeft)
    }

    @Test func realisticSwipeRightThroughCoordinator() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        // Start: relaxed open hand held still
        for i in 0..<3 {
            _ = coordinator.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: 0.4))
        }

        // First swipe right
        for i in 0..<5 {
            let x = 0.4 + 0.05 * Double(i)
            _ = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.1 + dt * Double(i), wristX: x))
        }

        // Brief pause
        _ = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.3, wristX: 0.6))

        // Second swipe right
        var event: GestureEvent?
        for i in 0..<5 {
            let x = 0.5 + 0.05 * Double(i)
            let output = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.5 + dt * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .alignRight)
    }

    // MARK: - Swipe does not trigger open/close

    @Test func swipeDoesNotTriggerOpenClose() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        // Relaxed open hand with moving wrist should not trigger expand/makeSmaller
        var events: [GestureCommand] = []
        for i in 0..<5 {
            let x = 0.5 - 0.05 * Double(i)
            let output = coordinator.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: x))
            if let event = output.event { events.append(event.command) }
        }
        _ = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.3, wristX: 0.3))
        for i in 0..<5 {
            let x = 0.4 - 0.05 * Double(i)
            let output = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.55 + dt * Double(i), wristX: x))
            if let event = output.event { events.append(event.command) }
        }

        #expect(!events.contains(.expand))
        #expect(!events.contains(.makeSmaller))
    }
}
