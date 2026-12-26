import Foundation

/// Rule 4: Expand and make-smaller recognition.
///
/// Expand: at least two opens within 1.5s, finishing open and held ~0.25s.
/// The first shape seen is the starting point, not a motion.
/// Open is 1.1 or more, closed is 0.85 or less.
///
/// Make smaller: openness falls from ≥1.0 to ≤0.65 within 0.4s,
/// then stays below 0.95 for 0.6s. If the hand reopens sooner,
/// it is not make-smaller and may be the start of expand.
nonisolated final class OpenCloseRecognizer: GestureRecognizing, @unchecked Sendable {
    private var lastState: HandAnalysis.HandState = .unknown
    private var hasBaseline = false
    private var openCount = 0
    private var lastOpenTime: TimeInterval?
    private var holdOpenStart: TimeInterval?

    private var closeStartOpenness: CGFloat?
    private var closeStartTime: TimeInterval?
    private var holdingClosed = false
    private var holdClosedStart: TimeInterval?

    var isHoldingClosed: Bool { holdingClosed }

    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput {
        let openness = HandAnalysis.handOpenness(snapshot)
        let state = HandAnalysis.handState(snapshot)
        let now = snapshot.timestamp

        if let result = checkMakeSmallerHold(openness: openness, now: now) {
            return result
        }

        if let result = trackExpand(state: state, now: now) {
            return result
        }

        if openCount == 0 {
            trackMakeSmallerClose(openness: openness, now: now)
        }

        return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: isActive)
    }

    func reset() {
        lastState = .unknown
        hasBaseline = false
        openCount = 0
        lastOpenTime = nil
        holdOpenStart = nil
        closeStartOpenness = nil
        closeStartTime = nil
        holdingClosed = false
        holdClosedStart = nil
    }

    // MARK: - Expand

    private func trackExpand(state: HandAnalysis.HandState, now: TimeInterval) -> GestureRecognizerOutput? {
        guard state != .unknown else { return nil }

        if state != lastState {
            if !hasBaseline {
                hasBaseline = true
                lastState = state
                return nil
            }
            if state == .open {
                if let lastOpen = lastOpenTime, now - lastOpen > GestureConfig.expandWindow {
                    openCount = 0
                }
                openCount += 1
                lastOpenTime = now
                holdOpenStart = now
            }
            lastState = state
        }

        if openCount >= 2, state == .open,
           let holdStart = holdOpenStart,
           now - holdStart >= GestureConfig.expandHoldDuration - 0.001 {
            let event = GestureEvent(command: .expand, timestamp: now)
            reset()
            return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
        }

        return nil
    }

    // MARK: - Make smaller

    private func trackMakeSmallerClose(openness: CGFloat?, now: TimeInterval) {
        guard !holdingClosed else { return }
        guard let openness else {
            closeStartTime = nil
            closeStartOpenness = nil
            return
        }

        if openness >= GestureConfig.makeSmallerOpenFloor {
            closeStartOpenness = openness
            closeStartTime = now
            return
        }

        guard let startTime = closeStartTime else { return }

        if openness <= GestureConfig.makeSmallerClosedCeiling,
           now - startTime <= GestureConfig.makeSmallerCloseWindow {
            holdingClosed = true
            holdClosedStart = now
        } else if now - startTime > GestureConfig.makeSmallerCloseWindow {
            closeStartTime = nil
            closeStartOpenness = nil
        }
    }

    private func checkMakeSmallerHold(openness: CGFloat?, now: TimeInterval) -> GestureRecognizerOutput? {
        guard holdingClosed, let holdStart = holdClosedStart else { return nil }

        if let openness, openness > GestureConfig.makeSmallerReopenCeiling {
            holdingClosed = false
            holdClosedStart = nil
            closeStartTime = nil
            closeStartOpenness = nil
            hasBaseline = true
            lastState = .open
            openCount = 2
            lastOpenTime = now
            holdOpenStart = now
            return nil
        }

        if now - holdStart >= GestureConfig.makeSmallerHoldDuration {
            let event = GestureEvent(command: .makeSmaller, timestamp: now)
            reset()
            return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
        }

        return GestureRecognizerOutput(
            event: nil,
            progress: GestureProgress(command: .makeSmaller, step: 1, total: 1),
            isActive: true
        )
    }

    // MARK: - Progress

    private var isActive: Bool {
        openCount > 0 || holdingClosed
    }

    private func currentProgress() -> GestureProgress? {
        if holdingClosed {
            return GestureProgress(command: .makeSmaller, step: 1, total: 1)
        }
        guard openCount > 0 else { return nil }
        return GestureProgress(command: .expand, step: min(openCount, 2), total: 2)
    }
}
