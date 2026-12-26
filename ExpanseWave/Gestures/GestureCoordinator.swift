import Foundation

/// Rules 8, 9, 10, 12: coordinates all recognizers.
///
/// Swipes are checked first on every frame. Expand, make-smaller, taps and
/// circles need the hand to stay roughly in place. After any command, ignore
/// everything for at least 0.8s and until the hand rests or leaves.
nonisolated final class GestureCoordinator: @unchecked Sendable {
    let openClose = OpenCloseRecognizer()
    let swipe = SwipeRecognizer()
    let tap = TapRecognizer()
    let circle = CircleRecognizer()

    private var recognizers: [GestureRecognizing] { [openClose, swipe, tap, circle] }

    private let smoother = LandmarkSmoother()
    private let speedTracker = WristSpeedTracker()
    private let wristTracker = WristTracker()

    private var lastCommandTime: TimeInterval?
    private var cooldownActive = false
    private var lastHandSeenTime: TimeInterval?

    private var pointingStartTime: TimeInterval?
    private var pointingConfirmed = false
    private var lastPointingSeenTime: TimeInterval?

    private(set) var debugOutput = DebugInfo()

    struct Output: Sendable {
        let event: GestureEvent?
        let progress: GestureProgress?
    }

    func process(_ snapshot: HandSnapshot) -> Output {
        let smoothed = smoother.smooth(snapshot)
        debugOutput.wristSpeed = speedTracker.update(smoothed)

        if let result = handleDropout(snapshot) { return result }
        lastHandSeenTime = snapshot.timestamp

        wristTracker.record(smoothed)

        if let result = handleCooldown(snapshot) { return result }
        updatePointingState(smoothed)

        return routeToRecognizers(smoothed)
    }

    func reset() {
        for r in recognizers { r.reset() }
        smoother.reset()
        speedTracker.reset()
        wristTracker.reset()
        cooldownActive = false
        lastCommandTime = nil
        lastHandSeenTime = nil
        clearPointingState()
        debugOutput = DebugInfo()
    }

    // MARK: - Dropout (rule 10)

    private func handleDropout(_ snapshot: HandSnapshot) -> Output? {
        guard snapshot.position(of: .wrist) == nil else { return nil }
        if let lastSeen = lastHandSeenTime,
           snapshot.timestamp - lastSeen > GestureConfig.dropoutTolerance {
            debugOutput.lastResetReason = "Hand lost"
            for r in recognizers { r.reset() }
            lastHandSeenTime = nil
            clearPointingState()
        }
        debugOutput.activeGesture = nil
        return Output(event: nil, progress: nil)
    }

    // MARK: - Cooldown (rule 9)

    private func handleCooldown(_ snapshot: HandSnapshot) -> Output? {
        guard cooldownActive, let commandTime = lastCommandTime else { return nil }
        if snapshot.timestamp - commandTime < GestureConfig.cooldownDuration
            || !wristTracker.isAtRest(wristSpeed: debugOutput.wristSpeed) {
            debugOutput.activeGesture = nil
            return Output(event: nil, progress: nil)
        }
        cooldownActive = false
        return nil
    }

    // MARK: - Pointing (rule 12)

    private func updatePointingState(_ snapshot: HandSnapshot) {
        let looksLikePointing = HandAnalysis.isPointingHand(snapshot)

        if looksLikePointing {
            lastPointingSeenTime = snapshot.timestamp
            if pointingStartTime == nil {
                pointingStartTime = snapshot.timestamp
            }
            if !pointingConfirmed,
               let start = pointingStartTime,
               snapshot.timestamp - start >= GestureConfig.pointingHoldDuration,
               !openClose.isHoldingClosed {
                pointingConfirmed = true
            }
        } else if let lastSeen = lastPointingSeenTime,
                  snapshot.timestamp - lastSeen > GestureConfig.pointingBreakTolerance {
            clearPointingState()
        }
    }

    private func clearPointingState() {
        pointingStartTime = nil
        pointingConfirmed = false
        lastPointingSeenTime = nil
    }

    // MARK: - Routing (rule 8)

    private func routeToRecognizers(_ snapshot: HandSnapshot) -> Output {
        let handIsOpen = HandAnalysis.isRelaxedOpenHand(snapshot)
        let travelling = wristTracker.isHandTravelling(snapshot)

        // Swipes: checked first, every frame, open hand only
        if handIsOpen {
            let swipeResult = swipe.process(snapshot)
            if let event = swipeResult.event { return fireCommand(event) }
        }

        // Open/close: hand roughly in place, not pointing
        if !travelling, !pointingConfirmed {
            let openCloseResult = openClose.process(snapshot)
            if let event = openCloseResult.event { return fireCommand(event) }
            if openCloseResult.isActive {
                debugOutput.gestureCount = openCloseResult.progress?.step
                debugOutput.activeGesture = "Open/Close"
                return Output(event: nil, progress: openCloseResult.progress)
            }
        }

        // Taps and circles: confirmed pointing, hand roughly in place.
        // Both run every frame. The tap recognizer's circle-area check
        // prevents taps from firing during circles.
        if pointingConfirmed, !travelling {
            let circleResult = circle.process(snapshot)
            let tapResult = tap.process(snapshot)

            if let event = circleResult.event { return fireCommand(event) }
            if let event = tapResult.event { return fireCommand(event) }

            if circleResult.isActive {
                debugOutput.activeGesture = "Circle"
                return Output(event: nil, progress: circleResult.progress)
            }
            if tapResult.isActive {
                debugOutput.gestureCount = tapResult.progress?.step
                debugOutput.activeGesture = "Tap"
                return Output(event: nil, progress: tapResult.progress)
            }
        }

        debugOutput.gestureCount = nil
        debugOutput.activeGesture = nil
        return Output(event: nil, progress: nil)
    }

    // MARK: - Command firing (rule 9)

    private func fireCommand(_ event: GestureEvent) -> Output {
        lastCommandTime = event.timestamp
        cooldownActive = true
        debugOutput.lastResetReason = "Cooldown"
        for r in recognizers { r.reset() }
        clearPointingState()
        debugOutput.activeGesture = nil
        return Output(event: event, progress: nil)
    }
}
