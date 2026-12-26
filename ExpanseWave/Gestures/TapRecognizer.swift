import Foundation

/// Rule 6: Upward taps measured as the index fingertip's height relative to
/// the wrist, in palm lengths. A tap is a rise of at least 0.25 from its
/// lowest point in the last 0.3s. The finger must drop by at least 0.12
/// before the next tap can count. Two taps within 1.2s trigger the command.
/// If the fingertip's path over the last 0.6s encloses more than 0.12
/// square palm lengths, it is part of a circle, not a tap.
nonisolated final class TapRecognizer: GestureRecognizing, @unchecked Sendable {
    private var taps: [TimeInterval] = []
    private var heightHistory: [(height: CGFloat, time: TimeInterval)] = []
    private var peakSinceLastTap: CGFloat = -.greatestFiniteMagnitude
    private var needsDrop = false
    private var pathHistory: [(x: CGFloat, y: CGFloat, time: TimeInterval)] = []

    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput {
        pruneOldTaps(before: snapshot.timestamp - GestureConfig.tapDoubleWindow)

        guard let wrist = snapshot.position(of: .wrist),
              let indexTip = snapshot.position(of: .indexTip),
              let palm = snapshot.palmSize(), palm > 0 else {
            return idleOutput()
        }

        let now = snapshot.timestamp
        let relativeHeight = (indexTip.y - wrist.y) / palm
        let relativeX = (indexTip.x - wrist.x) / palm

        pathHistory.append((x: relativeX, y: relativeHeight, time: now))
        pathHistory.removeAll { now - $0.time > 0.6 }

        heightHistory.append((height: relativeHeight, time: now))
        heightHistory.removeAll { now - $0.time > GestureConfig.tapRiseLookback }

        let lowestInWindow = heightHistory.min(by: { $0.height < $1.height })?.height
            ?? relativeHeight

        if needsDrop {
            if relativeHeight < peakSinceLastTap - GestureConfig.tapMinDrop {
                needsDrop = false
            }
            peakSinceLastTap = max(peakSinceLastTap, relativeHeight)
            return idleOutput()
        }

        let rise = relativeHeight - lowestInWindow
        guard rise >= GestureConfig.tapMinRise else {
            return idleOutput()
        }

        // Rule 6: reject if the recent path encloses enough area to be a circle
        if enclosedArea() > GestureConfig.tapCircleAreaThreshold {
            return idleOutput()
        }

        taps.append(now)
        needsDrop = true
        peakSinceLastTap = relativeHeight

        if taps.count >= 2 {
            let event = GestureEvent(command: .moveToMonitor, timestamp: now)
            reset()
            return GestureRecognizerOutput(event: event, progress: nil, isActive: false)
        }

        return idleOutput()
    }

    func reset() {
        taps.removeAll()
        heightHistory.removeAll()
        peakSinceLastTap = -.greatestFiniteMagnitude
        needsDrop = false
        pathHistory.removeAll()
    }

    // MARK: - Private

    private func enclosedArea() -> CGFloat {
        guard pathHistory.count >= 3 else { return 0 }
        var area: CGFloat = 0
        for i in 0..<pathHistory.count {
            let next = (i + 1) % pathHistory.count
            area += pathHistory[i].x * pathHistory[next].y
            area -= pathHistory[next].x * pathHistory[i].y
        }
        return abs(area) / 2
    }

    private func pruneOldTaps(before cutoff: TimeInterval) {
        taps.removeAll { $0 < cutoff }
    }

    private func idleOutput() -> GestureRecognizerOutput {
        let progress: GestureProgress? = taps.isEmpty ? nil :
            GestureProgress(command: .moveToMonitor, step: taps.count, total: 2)
        return GestureRecognizerOutput(event: nil, progress: progress, isActive: !taps.isEmpty)
    }
}
