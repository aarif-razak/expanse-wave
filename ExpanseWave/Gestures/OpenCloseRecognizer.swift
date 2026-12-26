import Foundation

nonisolated final class OpenCloseRecognizer: GestureRecognizing, @unchecked Sendable {
    private var transitions: [(state: HandAnalysis.HandState, time: TimeInterval)] = []
    private var lastState: HandAnalysis.HandState = .indeterminate
    private var holdStartTime: TimeInterval?
    private var previousSnapshot: HandSnapshot?

    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput {
        defer { previousSnapshot = snapshot }

        // Wrist-still routing is handled by GestureCoordinator — no check needed here.

        let state = HandAnalysis.handState(snapshot)

        if state != .indeterminate && state != lastState {
            transitions.append((state: state, time: snapshot.timestamp))
            pruneOldTransitions(before: snapshot.timestamp - GestureConfig.openCloseWindow)
            lastState = state
            holdStartTime = snapshot.timestamp
        }

        // Rule 4: wait until fingers hold still, then decide
        // Small epsilon to avoid floating-point boundary misses
        if let holdStart = holdStartTime,
           state != .indeterminate,
           snapshot.timestamp - holdStart >= GestureConfig.holdStillDuration - 0.001 {

            let opens = transitions.filter { $0.state == .open }.count
            let closes = transitions.filter { $0.state == .closed }.count

            if opens >= 2 && state == .open {
                let event = GestureEvent(command: .expand, timestamp: snapshot.timestamp)
                reset()
                return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
            }
            if closes >= 2 && state == .closed {
                let event = GestureEvent(command: .makeSmaller, timestamp: snapshot.timestamp)
                reset()
                return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
            }
        }

        let progress = currentProgress(state: state)
        return GestureRecognizerOutput(event: nil, progress: progress, isActive: !transitions.isEmpty)
    }

    func reset() {
        transitions.removeAll()
        lastState = .indeterminate
        holdStartTime = nil
        previousSnapshot = nil
    }

    private func pruneOldTransitions(before cutoff: TimeInterval) {
        transitions.removeAll { $0.time < cutoff }
    }

    private func currentProgress(state: HandAnalysis.HandState) -> GestureProgress? {
        guard !transitions.isEmpty else { return nil }

        let opens = transitions.filter { $0.state == .open }.count
        let closes = transitions.filter { $0.state == .closed }.count

        if opens >= closes && state == .open {
            return GestureProgress(command: .expand, step: min(opens, 2), total: 2)
        } else if closes >= opens && state == .closed {
            return GestureProgress(command: .makeSmaller, step: min(closes, 2), total: 2)
        } else if opens > 0 {
            return GestureProgress(command: .expand, step: min(opens, 2), total: 2)
        } else if closes > 0 {
            return GestureProgress(command: .makeSmaller, step: min(closes, 2), total: 2)
        }
        return nil
    }
}
