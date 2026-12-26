import Foundation

nonisolated final class TapRecognizer: GestureRecognizing, @unchecked Sendable {
    private var taps: [TimeInterval] = []
    private var previousSnapshot: HandSnapshot?
    private var previousIndexY: CGFloat?
    private var wasMovingUp = false

    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput {
        defer { previousSnapshot = snapshot }

        guard let prev = previousSnapshot else {
            previousIndexY = normalizedIndexY(snapshot)
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: false)
        }

        // Taps require a pointing hand (rule 12: only index extended)
        guard HandAnalysis.isPointingHand(snapshot) else {
            reset()
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: false)
        }

        guard let indexY = normalizedIndexY(snapshot),
              let prevY = previousIndexY,
              let palm = snapshot.palmSize(), palm > 0 else {
            previousIndexY = normalizedIndexY(snapshot)
            return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: !taps.isEmpty)
        }

        let dt = snapshot.timestamp - prev.timestamp
        guard dt > 0 else {
            return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: !taps.isEmpty)
        }

        let dy = (indexY - prevY) / palm
        let verticalSpeed = abs(dy) / dt

        // Check horizontal movement — must be mostly vertical
        let indexX = snapshot.position(of: .indexTip)?.x ?? 0
        let prevIndexX = prev.position(of: .indexTip)?.x ?? 0
        let dx = abs(indexX - prevIndexX) / palm
        let horizontalSpeed = dx / dt

        // Rule 6: movement must be mostly vertical
        let isMostlyVertical = verticalSpeed > horizontalSpeed * (1.0 / GestureConfig.tapMaxHorizontalRatio)

        // Upward in screen coords = negative y in Vision coords (y increases upward)
        let isMovingUp = dy > 0 && verticalSpeed >= GestureConfig.tapMinFlickSpeed && isMostlyVertical

        // Detect upward flick ending (was going up, now stopped or going down)
        if wasMovingUp && !isMovingUp {
            taps.append(snapshot.timestamp)
            pruneOldTaps(before: snapshot.timestamp - GestureConfig.doubleMotionWindow)

            if taps.count >= 2 {
                let event = GestureEvent(command: .moveToMonitor, timestamp: snapshot.timestamp)
                reset()
                return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
            }
        }

        wasMovingUp = isMovingUp
        previousIndexY = indexY

        return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: !taps.isEmpty)
    }

    func reset() {
        taps.removeAll()
        previousSnapshot = nil
        previousIndexY = nil
        wasMovingUp = false
    }

    private func normalizedIndexY(_ snapshot: HandSnapshot) -> CGFloat? {
        snapshot.position(of: .indexTip)?.y
    }

    private func pruneOldTaps(before cutoff: TimeInterval) {
        taps.removeAll { $0 < cutoff }
    }

    private func currentProgress() -> GestureProgress? {
        guard !taps.isEmpty else { return nil }
        return GestureProgress(command: .moveToMonitor, step: taps.count, total: 2)
    }
}
