import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

/// All swipe tests run through GestureCoordinator with realistic hand shapes.
struct SwipeRecognizerTests {

    private func jitteredOpenHand(
        at time: TimeInterval, wristX: CGFloat, wristY: CGFloat = 0.3
    ) -> HandSnapshot {
        let jitter = 0.002 * sin(time * 17.3)
        return TestHelpers.relaxedOpenHand(at: time, wristX: wristX + jitter, wristY: wristY + jitter)
    }

    // Helper: feed still open-hand frames
    private func armSwipe(
        _ coordinator: GestureCoordinator, at wristX: CGFloat, startTime: TimeInterval, frames: Int = 6
    ) {
        let dt = 0.03
        for i in 0..<frames {
            _ = coordinator.process(jitteredOpenHand(at: startTime + dt * Double(i), wristX: wristX))
        }
    }

    // Helper: sweep hand from startX to endX
    private func sweep(
        _ coordinator: GestureCoordinator,
        from startX: CGFloat, to endX: CGFloat,
        startTime: TimeInterval, frames: Int = 8
    ) -> GestureEvent? {
        let dt = 0.03
        var event: GestureEvent?
        for i in 0..<frames {
            let fraction = Double(i) / Double(frames - 1)
            let x = startX + (endX - startX) * fraction
            let output = coordinator.process(jitteredOpenHand(at: startTime + dt * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        return event
    }

    // MARK: - Strong swipe triggers

    @Test func strongSwipeLeftTriggersAlignLeft() {
        let coordinator = GestureCoordinator()
        armSwipe(coordinator, at: 0.6, startTime: 0.0)
        let event = sweep(coordinator, from: 0.6, to: 0.25, startTime: 0.2)
        #expect(event?.command == .alignLeft)
    }

    @Test func strongSwipeRightTriggersAlignRight() {
        let coordinator = GestureCoordinator()
        armSwipe(coordinator, at: 0.3, startTime: 0.0)
        let event = sweep(coordinator, from: 0.3, to: 0.65, startTime: 0.2)
        #expect(event?.command == .alignRight)
    }

    // MARK: - Return stroke does not trigger opposite

    @Test func returnStrokeDoesNotTriggerOpposite() {
        let coordinator = GestureCoordinator()
        armSwipe(coordinator, at: 0.6, startTime: 0.0)

        let leftEvent = sweep(coordinator, from: 0.6, to: 0.25, startTime: 0.2)
        #expect(leftEvent?.command == .alignLeft)

        // Wait out cooldown but stay within the 1.5s reverse block window
        for i in 0..<10 {
            _ = coordinator.process(jitteredOpenHand(at: 0.85 + 0.03 * Double(i), wristX: 0.25))
        }

        // Hand returns right — must NOT trigger alignRight
        armSwipe(coordinator, at: 0.25, startTime: 1.15)
        let rightEvent = sweep(coordinator, from: 0.25, to: 0.6, startTime: 1.35)
        #expect(rightEvent == nil)
    }

    // MARK: - Rejections

    @Test func slowDriftDoesNotTrigger() {
        let coordinator = GestureCoordinator()
        armSwipe(coordinator, at: 0.5, startTime: 0.0)

        var event: GestureEvent?
        for i in 0..<30 {
            let x = 0.5 - 0.01 * Double(i)
            let output = coordinator.process(jitteredOpenHand(at: 0.2 + 0.07 * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        #expect(event == nil)
    }

    @Test func shortMovementDoesNotTrigger() {
        let coordinator = GestureCoordinator()
        armSwipe(coordinator, at: 0.5, startTime: 0.0)

        var event: GestureEvent?
        for i in 0..<5 {
            let x = 0.5 - 0.02 * Double(i)
            let output = coordinator.process(jitteredOpenHand(at: 0.2 + 0.03 * Double(i), wristX: x))
            if output.event != nil { event = output.event }
        }
        for i in 0..<5 {
            let output = coordinator.process(jitteredOpenHand(at: 0.4 + 0.03 * Double(i), wristX: 0.42))
            if output.event != nil { event = output.event }
        }
        #expect(event == nil)
    }

    // MARK: - Blocked direction clears after delay

    @Test func blockedDirectionClearsAfterDelay() {
        let coordinator = GestureCoordinator()
        armSwipe(coordinator, at: 0.6, startTime: 0.0)

        let leftEvent = sweep(coordinator, from: 0.6, to: 0.25, startTime: 0.2)
        #expect(leftEvent?.command == .alignLeft)

        // Wait 2 seconds (past cooldown + 1.5s block clear)
        for i in 0..<10 {
            _ = coordinator.process(jitteredOpenHand(at: 1.5 + 0.03 * Double(i), wristX: 0.25))
        }

        armSwipe(coordinator, at: 0.25, startTime: 2.0)
        let rightEvent = sweep(coordinator, from: 0.25, to: 0.6, startTime: 2.2)
        #expect(rightEvent?.command == .alignRight)
    }

    // MARK: - Swipe never triggers Monitor

    @Test func swipeNeverTriggersMonitor() {
        let coordinator = GestureCoordinator()
        armSwipe(coordinator, at: 0.6, startTime: 0.0)

        var events: [GestureCommand] = []
        let dt = 0.03
        for i in 0..<10 {
            let x = 0.6 - 0.04 * Double(i)
            let output = coordinator.process(jitteredOpenHand(at: 0.2 + dt * Double(i), wristX: x))
            if let event = output.event { events.append(event.command) }
        }
        #expect(!events.contains(.moveToMonitor))
    }
}
