import CoreGraphics
import Foundation

/// Rule 7: Circle measured relative to the wrist, over 0.5–1.5 seconds.
/// The path must be ≥0.3 palm lengths wide and tall, turn ≥300° around its
/// center in one direction, and enclose ≥60% of the fitted oval.
nonisolated final class CircleRecognizer: GestureRecognizing, @unchecked Sendable {
    private var points: [(x: CGFloat, y: CGFloat, time: TimeInterval)] = []

    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput {
        guard let wrist = snapshot.position(of: .wrist),
              let indexTip = snapshot.position(of: .indexTip),
              let palm = snapshot.palmSize(), palm > 0 else {
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: !points.isEmpty)
        }

        let relX = (indexTip.x - wrist.x) / palm
        let relY = (indexTip.y - wrist.y) / palm
        let now = snapshot.timestamp

        points.append((x: relX, y: relY, time: now))

        // Prune points older than max duration
        let cutoff = now - GestureConfig.circleMaxDuration
        points.removeAll { $0.time < cutoff }

        guard points.count >= 6 else {
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: true)
        }

        let duration = now - points[0].time
        guard duration >= GestureConfig.circleMinDuration else {
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: true)
        }

        // Bounding box in palm lengths
        let xs = points.map(\.x)
        let ys = points.map(\.y)
        let minX = xs.min()!, maxX = xs.max()!
        let minY = ys.min()!, maxY = ys.max()!
        let width = maxX - minX
        let height = maxY - minY

        guard width >= GestureConfig.circleMinSize,
              height >= GestureConfig.circleMinSize else {
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: true)
        }

        let centerX = (minX + maxX) / 2
        let centerY = (minY + maxY) / 2

        // Total swept angle
        let totalDegrees = abs(sweptAngle(centerX: centerX, centerY: centerY)) * 180 / .pi
        guard totalDegrees >= GestureConfig.circleMinDegrees else {
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: true)
        }

        // Fill ratio: enclosed area vs fitted oval area
        let enclosedArea = shoelaceArea()
        let ovalArea = .pi * (width / 2) * (height / 2)
        guard ovalArea > 0 else {
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: true)
        }
        let fillRatio = enclosedArea / ovalArea
        guard fillRatio >= GestureConfig.circleMinFillRatio else {
            return GestureRecognizerOutput(event: nil, progress: nil, isActive: true)
        }

        let event = GestureEvent(command: .undo, timestamp: snapshot.timestamp)
        reset()
        return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
    }

    func reset() {
        points.removeAll()
    }

    // MARK: - Private

    private func sweptAngle(centerX: CGFloat, centerY: CGFloat) -> CGFloat {
        guard points.count >= 2 else { return 0 }
        var total: CGFloat = 0
        var prevAngle = atan2(points[0].y - centerY, points[0].x - centerX)

        for i in 1..<points.count {
            let angle = atan2(points[i].y - centerY, points[i].x - centerX)
            var delta = angle - prevAngle
            while delta > .pi { delta -= 2 * .pi }
            while delta < -.pi { delta += 2 * .pi }
            total += delta
            prevAngle = angle
        }
        return total
    }

    private func shoelaceArea() -> CGFloat {
        guard points.count >= 3 else { return 0 }
        var area: CGFloat = 0
        for i in 0..<points.count {
            let j = (i + 1) % points.count
            area += points[i].x * points[j].y
            area -= points[j].x * points[i].y
        }
        return abs(area) / 2
    }
}
