import Foundation

/// Rule 3: smooth landmarks and ignore low-confidence points.
nonisolated final class LandmarkSmoother: @unchecked Sendable {
    private var positions: [JointName: CGPoint] = [:]

    func smooth(_ snapshot: HandSnapshot) -> HandSnapshot {
        let alpha = GestureConfig.smoothingFactor
        var newLandmarks: [JointName: HandLandmark] = [:]

        for (joint, lm) in snapshot.landmarks {
            guard lm.confidence > GestureConfig.minConfidence else {
                newLandmarks[joint] = lm
                continue
            }
            if let prev = positions[joint] {
                let x = prev.x + alpha * (lm.position.x - prev.x)
                let y = prev.y + alpha * (lm.position.y - prev.y)
                let smoothed = CGPoint(x: x, y: y)
                positions[joint] = smoothed
                newLandmarks[joint] = HandLandmark(position: smoothed, confidence: lm.confidence)
            } else {
                positions[joint] = lm.position
                newLandmarks[joint] = lm
            }
        }

        // Drop stored positions for joints no longer in the snapshot
        for key in positions.keys where snapshot.landmarks[key] == nil {
            positions.removeValue(forKey: key)
        }

        return HandSnapshot(
            landmarks: newLandmarks,
            timestamp: snapshot.timestamp,
            aspectRatio: snapshot.aspectRatio
        )
    }

    func reset() {
        positions = [:]
    }
}
