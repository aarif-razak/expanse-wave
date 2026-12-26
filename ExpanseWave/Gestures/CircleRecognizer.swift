import CoreGraphics
import Foundation

nonisolated final class CircleRecognizer: GestureRecognizing, @unchecked Sendable {
    private var points: [CGPoint] = []
    private var startTime: TimeInterval?

    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput {
        guard HandAnalysis.isPointingHand(snapshot) else {
            reset()
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: false)
        }

        guard let indexTip = snapshot.position(of: .indexTip),
              let palm = snapshot.palmSize(), palm > 0 else {
            return GestureRecognizerOutput(event: nil, progress: currentProgress(palm: 0), isActive: !points.isEmpty)
        }

        if startTime == nil {
            startTime = snapshot.timestamp
        }

        if snapshot.timestamp - (startTime ?? snapshot.timestamp) > GestureConfig.circleTimeout {
            reset()
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: false)
        }

        points.append(indexTip)

        guard points.count >= 4 else {
            return GestureRecognizerOutput(event: nil, progress: currentProgress(palm: palm), isActive: true)
        }

        let center = centroid()

        // Rule 7: minimum radius — check the current point
        let radius = hypot(indexTip.x - center.x, indexTip.y - center.y) / palm
        guard radius >= GestureConfig.circleMinRadius else {
            return GestureRecognizerOutput(event: nil, progress: currentProgress(palm: palm), isActive: true)
        }

        // Reject up-and-down oscillation
        if isOscillating(center: center) {
            reset()
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: false)
        }

        // Recompute total swept angle from scratch using the fixed centroid
        let totalDegrees = abs(sweptAngle(center: center)) * 180 / .pi

        if totalDegrees >= GestureConfig.circleMinDegrees {
            let event = GestureEvent(command: .undo, timestamp: snapshot.timestamp)
            reset()
            return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
        }

        return GestureRecognizerOutput(event: nil, progress: currentProgress(palm: palm), isActive: true)
    }

    func reset() {
        points.removeAll()
        startTime = nil
    }

    private func centroid() -> CGPoint {
        guard !points.isEmpty else { return .zero }
        let sumX = points.reduce(0.0) { $0 + $1.x }
        let sumY = points.reduce(0.0) { $0 + $1.y }
        return CGPoint(x: sumX / CGFloat(points.count), y: sumY / CGFloat(points.count))
    }

    // Compute total swept angle around center, accumulating signed deltas
    private func sweptAngle(center: CGPoint) -> CGFloat {
        guard points.count >= 2 else { return 0 }
        var total: CGFloat = 0
        var prevAngle = atan2(points[0].y - center.y, points[0].x - center.x)

        for i in 1..<points.count {
            let angle = atan2(points[i].y - center.y, points[i].x - center.x)
            var delta = angle - prevAngle
            while delta > .pi { delta -= 2 * .pi }
            while delta < -.pi { delta += 2 * .pi }
            // Reject large jumps
            if abs(delta) < GestureConfig.circleMaxAngleJitter * .pi / 180 {
                total += delta
            }
            prevAngle = angle
        }
        return total
    }

    private func isOscillating(center: CGPoint) -> Bool {
        guard points.count >= 8 else { return false }

        var reversals = 0
        var lastDelta: CGFloat = 0

        for i in 1..<points.count {
            let angle = atan2(points[i].y - center.y, points[i].x - center.x)
            let prev = atan2(points[i-1].y - center.y, points[i-1].x - center.x)
            var delta = angle - prev
            while delta > .pi { delta -= 2 * .pi }
            while delta < -.pi { delta += 2 * .pi }

            if lastDelta != 0 && delta != 0 {
                if (lastDelta > 0) != (delta > 0) {
                    reversals += 1
                }
            }
            if delta != 0 { lastDelta = delta }
        }

        return reversals > points.count / 3
    }

    private func currentProgress(palm: CGFloat) -> GestureProgress? {
        guard points.count >= 4 else { return nil }
        let center = centroid()
        let degrees = abs(sweptAngle(center: center)) * 180 / .pi
        guard degrees > 5 else { return nil }
        let fraction = min(degrees / GestureConfig.circleMinDegrees, 1.0)
        return GestureProgress(command: .undo, step: Int(fraction * 100), total: 100)
    }
}
