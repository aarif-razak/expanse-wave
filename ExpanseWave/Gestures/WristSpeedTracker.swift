import Foundation

nonisolated final class WristSpeedTracker: @unchecked Sendable {
    private var history: [(speed: CGFloat, time: TimeInterval)] = []
    private var previousSnapshot: HandSnapshot?

    func update(_ snapshot: HandSnapshot) -> CGFloat? {
        defer { previousSnapshot = snapshot }
        if let prev = previousSnapshot,
           let speed = HandAnalysis.wristSpeed(current: snapshot, previous: prev) {
            history.append((speed: speed, time: snapshot.timestamp))
        }
        let cutoff = snapshot.timestamp - GestureConfig.wristSpeedAveragingWindow
        history.removeAll { $0.time < cutoff }
        guard !history.isEmpty else { return nil }
        return history.reduce(0) { $0 + $1.speed } / CGFloat(history.count)
    }

    func reset() {
        history.removeAll()
        previousSnapshot = nil
    }
}
