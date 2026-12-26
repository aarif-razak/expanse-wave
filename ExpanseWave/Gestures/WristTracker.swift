import Foundation

/// Tracks recent wrist positions for the travelling check (rule 4)
/// and rest detection (rule 9).
nonisolated final class WristTracker: @unchecked Sendable {
    private var history: [(position: CGPoint, time: TimeInterval)] = []

    func record(_ snapshot: HandSnapshot) {
        guard let wrist = snapshot.position(of: .wrist) else { return }
        let now = snapshot.timestamp
        history.append((position: wrist, time: now))
        history.removeAll { now - $0.time > GestureConfig.restWindow }
    }

    func isHandTravelling(_ snapshot: HandSnapshot) -> Bool {
        guard let wrist = snapshot.position(of: .wrist),
              let palm = snapshot.palmSize(), palm > 0 else { return false }
        let cutoff = snapshot.timestamp - GestureConfig.travellingWindow
        let older = history.filter { $0.time <= cutoff }
        guard let ref = older.last ?? history.first else { return false }
        let travel = hypot(wrist.x - ref.position.x,
                           wrist.y - ref.position.y) / palm
        return travel > GestureConfig.travellingThreshold
    }

    func isAtRest(wristSpeed: CGFloat?) -> Bool {
        if let speed = wristSpeed {
            return speed < GestureConfig.restMaxTravel / GestureConfig.restWindow
        }
        guard let first = history.first,
              let last = history.last else { return true }
        let travel = hypot(last.position.x - first.position.x,
                           last.position.y - first.position.y)
        return travel < 0.01
    }

    func reset() {
        history.removeAll()
    }
}
