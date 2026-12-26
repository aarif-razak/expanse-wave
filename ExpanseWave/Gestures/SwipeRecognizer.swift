import Foundation

/// Rule 5: Swipe is measured from the middle knuckle. The knuckle must travel
/// at least 0.9 palm lengths within 0.25 seconds, more sideways than vertical.
/// The wrist must move the same direction by any amount. At least 3 fingers
/// must have been extended at the start. No pause needed first.
/// After a swipe, ignore the opposite direction for 1.5 seconds.
nonisolated final class SwipeRecognizer: GestureRecognizing, @unchecked Sendable {
    private struct Entry {
        let knuckle: CGPoint
        let wrist: CGPoint
        let time: TimeInterval
        let visibleFingers: Int
    }

    private var history: [Entry] = []
    private var blockedDirection: GestureCommand?
    private var blockedTime: TimeInterval?

    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput {
        clearExpiredBlock(at: snapshot.timestamp)

        guard let wrist = snapshot.position(of: .wrist),
              let knuckle = snapshot.position(of: .middleMCP),
              let palm = snapshot.palmSize(), palm > 0 else {
            return idle()
        }

        let now = snapshot.timestamp
        let fingerCount = HandAnalysis.visibleFingertipCount(snapshot)

        // Remove entries outside the 0.25s window
        history.removeAll { now - $0.time > GestureConfig.swipeWindow }
        history.append(Entry(knuckle: knuckle, wrist: wrist, time: now, visibleFingers: fingerCount))

        guard let first = history.first else { return idle() }

        let knuckleDx = (knuckle.x - first.knuckle.x) / palm
        let knuckleDy = (knuckle.y - first.knuckle.y) / palm
        let wristDx = (wrist.x - first.wrist.x) / palm

        let absKnuckleDx = abs(knuckleDx)
        let absKnuckleDy = abs(knuckleDy)

        guard absKnuckleDx >= GestureConfig.swipeMinDistance,
              absKnuckleDx > absKnuckleDy else {
            return idle()
        }

        let sameDirection = (knuckleDx > 0 && wristDx > 0) || (knuckleDx < 0 && wristDx < 0)
        guard sameDirection else { return idle() }

        // Rule 5: at least 3 fingers visible at the start
        guard first.visibleFingers >= 3 else { return idle() }

        return fireSwipe(knuckleDx: knuckleDx, timestamp: now)
    }

    func reset() {
        history.removeAll()
    }

    // MARK: - Private

    private func fireSwipe(knuckleDx: CGFloat, timestamp: TimeInterval) -> GestureRecognizerOutput {
        let command: GestureCommand = knuckleDx > 0 ? .alignRight : .alignLeft
        if command == blockedDirection {
            reset()
            return idle()
        }
        let opposite: GestureCommand = command == .alignLeft ? .alignRight : .alignLeft
        reset()
        blockedDirection = opposite
        blockedTime = timestamp
        return GestureRecognizerOutput(
            event: GestureEvent(command: command, timestamp: timestamp),
            progress: nil, isActive: false
        )
    }

    private func clearExpiredBlock(at time: TimeInterval) {
        if let bt = blockedTime, time - bt > GestureConfig.swipeReverseBlockDuration {
            blockedDirection = nil
            blockedTime = nil
        }
    }

    private func idle() -> GestureRecognizerOutput {
        GestureRecognizerOutput(event: nil, progress: nil, isActive: false)
    }
}
