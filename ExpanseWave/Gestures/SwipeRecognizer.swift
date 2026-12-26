import Foundation

nonisolated final class SwipeRecognizer: GestureRecognizing, @unchecked Sendable {
    private struct Stroke {
        let direction: Direction
        let time: TimeInterval
    }

    enum Direction {
        case left, right
    }

    private var strokes: [Stroke] = []
    private var lockedDirection: Direction?
    private var previousSnapshot: HandSnapshot?
    private var strokeInProgress = false

    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput {
        defer { previousSnapshot = snapshot }

        guard let prev = previousSnapshot else {
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: false)
        }

        // Swipes require a relaxed open hand
        guard HandAnalysis.isRelaxedOpenHand(snapshot) else {
            if !strokes.isEmpty {
                // Hand shape changed mid-gesture — keep state briefly
                return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: true)
            }
            reset()
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: false)
        }

        guard let wristNow = snapshot.position(of: .wrist),
              let wristPrev = prev.position(of: .wrist),
              let palm = snapshot.palmSize(), palm > 0 else {
            return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: !strokes.isEmpty)
        }

        let dt = snapshot.timestamp - prev.timestamp
        guard dt > 0 else {
            return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: !strokes.isEmpty)
        }

        let dx = (wristNow.x - wristPrev.x) / palm
        let dy = (wristNow.y - wristPrev.y) / palm
        let horizontalSpeed = abs(dx) / dt
        let verticalSpeed = abs(dy) / dt

        // Must be primarily horizontal
        guard horizontalSpeed > verticalSpeed else {
            if horizontalSpeed < GestureConfig.wristMovingMinSpeed {
                strokeInProgress = false
            }
            return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: !strokes.isEmpty)
        }

        let direction: Direction = dx < 0 ? .left : .right

        // Reset strokeInProgress when direction reverses or hand slows
        if let locked = lockedDirection, direction != locked {
            strokeInProgress = false
        }

        if horizontalSpeed >= GestureConfig.swipeMinSpeed && !strokeInProgress {
            // If we have a locked direction, ignore return strokes
            if let locked = lockedDirection {
                if direction == locked {
                    strokeInProgress = true
                    strokes.append(Stroke(direction: direction, time: snapshot.timestamp))
                    pruneOldStrokes(before: snapshot.timestamp - GestureConfig.doubleMotionWindow)
                }
                // Opposite direction = return stroke: don't set strokeInProgress
            } else {
                strokeInProgress = true
                lockedDirection = direction
                strokes.append(Stroke(direction: direction, time: snapshot.timestamp))
            }

            // Check for two strokes in the same direction
            let matchingStrokes = strokes.filter { $0.direction == (lockedDirection ?? direction) }
            if matchingStrokes.count >= 2 {
                let command: GestureCommand = direction == .left ? .alignLeft : .alignRight
                let event = GestureEvent(command: command, timestamp: snapshot.timestamp)
                reset()
                return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
            }
        } else if horizontalSpeed < GestureConfig.wristMovingMinSpeed {
            strokeInProgress = false
        }

        return GestureRecognizerOutput(event: nil, progress: currentProgress(), isActive: !strokes.isEmpty)
    }

    func reset() {
        strokes.removeAll()
        lockedDirection = nil
        previousSnapshot = nil
        strokeInProgress = false
    }

    private func pruneOldStrokes(before cutoff: TimeInterval) {
        strokes.removeAll { $0.time < cutoff }
        if strokes.isEmpty {
            lockedDirection = nil
        }
    }

    private func currentProgress() -> GestureProgress? {
        guard let dir = lockedDirection, !strokes.isEmpty else { return nil }
        let command: GestureCommand = dir == .left ? .alignLeft : .alignRight
        return GestureProgress(command: command, step: strokes.count, total: 2)
    }
}
