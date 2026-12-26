import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

struct GestureCoordinatorTests {
    // MARK: - Cooldown (rule 9)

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
            #expect(Bool(false), "Expected expand event")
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

        // Hold pointing still to satisfy pointing hold duration (0.3s)
        for i in 0..<12 {
            _ = coordinator.process(TestHelpers.pointingHand(at: 0.03 * Double(i)))
        }

        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            startTime: 0.4,
            duration: 1.0,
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

        // Pointing hand tapping should not trigger expand or make-smaller
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.0, indexTipY: 0.60))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.03, indexTipY: 0.64))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.06, indexTipY: 0.68))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.09, indexTipY: 0.68))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.20, indexTipY: 0.62))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.25, indexTipY: 0.60))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.30, indexTipY: 0.60))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.33, indexTipY: 0.64))
        _ = coordinator.process(TestHelpers.pointingHand(at: 0.36, indexTipY: 0.68))
        let output = coordinator.process(TestHelpers.pointingHand(at: 0.39, indexTipY: 0.68))

        if let event = output.event {
            #expect(event.command != .expand)
            #expect(event.command != .makeSmaller)
        }
    }

    // MARK: - Hand shape recognition

    @Test func relaxedOpenHandDetected() {
        let snapshot = TestHelpers.relaxedOpenHand(at: 0)
        #expect(HandAnalysis.isRelaxedOpenHand(snapshot))
    }

    @Test func pointingHandIsNotOpenHand() {
        let snapshot = TestHelpers.pointingHand(at: 0)
        #expect(!HandAnalysis.isRelaxedOpenHand(snapshot))
    }

    @Test func fistIsNotRecognizedAsOpenHand() {
        let snapshot = TestHelpers.fistHand(at: 0)
        #expect(!HandAnalysis.isRelaxedOpenHand(snapshot))
        #expect(HandAnalysis.handState(snapshot) == .closed)
    }

    // MARK: - Mutual exclusion (rule 8)

    @Test func swipeDoesNotTriggerOpenClose() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        // Arm: relaxed open hand held still
        for i in 0..<6 {
            _ = coordinator.process(TestHelpers.relaxedOpenHand(at: dt * Double(i), wristX: 0.6))
        }

        // Strong swipe left
        var events: [GestureCommand] = []
        for i in 0..<10 {
            let x = 0.6 - 0.04 * Double(i)
            let output = coordinator.process(TestHelpers.relaxedOpenHand(at: 0.2 + dt * Double(i), wristX: x))
            if let event = output.event { events.append(event.command) }
        }

        #expect(!events.contains(.expand))
        #expect(!events.contains(.makeSmaller))
    }

    // MARK: - No hand handling

    @Test func noHandProducesNothing() {
        let coordinator = GestureCoordinator()
        let empty = HandSnapshot(landmarks: [:], timestamp: 0.0, aspectRatio: 16.0 / 9.0)
        let output = coordinator.process(empty)
        #expect(output.event == nil)
        #expect(output.progress == nil)
    }

    @Test func handDisappearingResetsState() {
        let coordinator = GestureCoordinator()

        _ = coordinator.process(TestHelpers.fistHand(at: 0))
        _ = coordinator.process(TestHelpers.openHand(at: 0.03))

        // Hand disappears for longer than dropout tolerance
        let empty = HandSnapshot(landmarks: [:], timestamp: 0.3, aspectRatio: 16.0 / 9.0)
        let output = coordinator.process(empty)
        #expect(output.event == nil)
        #expect(output.progress == nil)
    }

    // MARK: - Long spiral undoes only once (rule 9)

    @Test func longSpiralUndoesOnlyOnceThroughCoordinator() {
        let coordinator = GestureCoordinator()

        // Hold pointing still to satisfy hold duration (0.3s)
        for i in 0..<12 {
            _ = coordinator.process(TestHelpers.pointingHand(at: 0.03 * Double(i)))
        }

        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            startTime: 0.4,
            duration: 1.4,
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

        // Hand comes back — continue: fist -> open -> hold
        _ = coordinator.process(TestHelpers.fistHand(at: dt + 0.15))
        _ = coordinator.process(TestHelpers.openHand(at: dt + 0.18))

        var event: GestureEvent?
        for i in 1...10 {
            let output = coordinator.process(TestHelpers.openHand(at: dt + 0.18 + 0.025 * Double(i)))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .expand)
    }

    // MARK: - First shape is baseline, not a motion (rule 4)

    @Test func showingOpenHandShowsNoProgress() {
        let coordinator = GestureCoordinator()
        let output = coordinator.process(TestHelpers.openHand(at: 0))
        #expect(output.progress == nil)
    }

    @Test func singleOpenCloseCycleDoesNotTrigger() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        // fist (baseline) -> open (1st motion) -> hold
        _ = coordinator.process(TestHelpers.fistHand(at: 0))
        _ = coordinator.process(TestHelpers.openHand(at: dt))

        var event: GestureEvent?
        for i in 1...10 {
            let output = coordinator.process(TestHelpers.openHand(at: dt + 0.025 * Double(i)))
            if output.event != nil { event = output.event }
        }
        #expect(event == nil)
    }

    // MARK: - Still pointing finger does not trigger Monitor

    @Test func stillPointingFingerDoesNotTriggerMonitor() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        var events: [GestureCommand] = []
        for i in 0..<30 {
            let jitterY = 0.63 + 0.001 * sin(Double(i) * 0.5)
            let output = coordinator.process(
                TestHelpers.pointingHand(at: dt * Double(i), indexTipY: jitterY)
            )
            if let event = output.event { events.append(event.command) }
        }
        #expect(!events.contains(.moveToMonitor))
    }

    @Test func fullCircleDoesNotTriggerMonitor() {
        let coordinator = GestureCoordinator()

        for i in 0..<12 {
            _ = coordinator.process(TestHelpers.pointingHand(at: 0.03 * Double(i)))
        }

        let snapshots = TestHelpers.circleSequence(
            radius: 0.05,
            startTime: 0.4,
            duration: 1.0,
            steps: 40,
            degrees: 360
        )

        var events: [GestureCommand] = []
        for snapshot in snapshots {
            let output = coordinator.process(snapshot)
            if let event = output.event { events.append(event.command) }
        }
        #expect(!events.contains(.moveToMonitor))
    }

    // MARK: - Two real taps trigger monitor

    @Test func twoRealTapsTriggerMonitor() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        // Warm up with still frames so pointing hold duration (0.3s) is met
        for i in 0..<12 {
            _ = coordinator.process(TestHelpers.pointingHand(at: dt * Double(i), indexTipY: 0.60))
        }

        let t0 = dt * 12

        // First upward tap
        _ = coordinator.process(TestHelpers.pointingHand(at: t0, indexTipY: 0.60))
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + dt, indexTipY: 0.63))
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + dt * 2, indexTipY: 0.66))
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + dt * 3, indexTipY: 0.69))
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + dt * 4, indexTipY: 0.72))
        // Tap stops
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + dt * 5, indexTipY: 0.72))
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + dt * 6, indexTipY: 0.72))

        // Drop back down
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + 0.30, indexTipY: 0.64))
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + 0.35, indexTipY: 0.60))
        _ = coordinator.process(TestHelpers.pointingHand(at: t0 + 0.40, indexTipY: 0.60))

        // Second upward tap
        var event: GestureEvent?
        let secondTapFrames: [(TimeInterval, CGFloat)] = [
            (t0 + 0.45, 0.60),
            (t0 + 0.45 + dt, 0.63),
            (t0 + 0.45 + dt * 2, 0.66),
            (t0 + 0.45 + dt * 3, 0.69),
            (t0 + 0.45 + dt * 4, 0.72),
            (t0 + 0.45 + dt * 5, 0.72),
            (t0 + 0.45 + dt * 6, 0.72),
        ]
        for (time, tipY) in secondTapFrames {
            let output = coordinator.process(TestHelpers.pointingHand(at: time, indexTipY: tipY))
            if output.event != nil { event = output.event }
        }

        #expect(event?.command == .moveToMonitor)
    }

    // MARK: - Blurred tips

    @Test func blurredTipHandNeverTriggersMonitor() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        var events: [GestureCommand] = []
        for i in 0..<30 {
            let output = coordinator.process(
                TestHelpers.openHandWithBlurredTips(at: dt * Double(i), wristX: 0.5))
            if let event = output.event { events.append(event.command) }
        }
        #expect(!events.contains(.moveToMonitor))
    }

    // MARK: - Open/close with minor jitter

    @Test func openCloseWorksWithMinorJitter() {
        let coordinator = GestureCoordinator()
        let dt = 0.03

        _ = coordinator.process(TestHelpers.fistHand(at: 0, wristX: 0.500))
        _ = coordinator.process(TestHelpers.openHand(at: dt, wristX: 0.502))
        _ = coordinator.process(TestHelpers.fistHand(at: dt * 2, wristX: 0.498))
        _ = coordinator.process(TestHelpers.openHand(at: dt * 3, wristX: 0.501))

        var event: GestureEvent?
        for i in 1...10 {
            let output = coordinator.process(TestHelpers.openHand(at: dt * 3 + 0.025 * Double(i), wristX: 0.500))
            if output.event != nil { event = output.event }
        }
        #expect(event?.command == .expand)
    }
}
