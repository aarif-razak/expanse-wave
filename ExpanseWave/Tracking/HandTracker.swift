import CoreMedia
import Vision

struct TrackingResult: Sendable {
    let snapshot: HandSnapshot
    let rawPositions: [JointName: CGPoint]
}

final class HandTracker: @unchecked Sendable {
    private let request = VNDetectHumanHandPoseRequest()
    private var trackedWrist: CGPoint?
    private let lock = NSLock()

    init() {
        request.maximumHandCount = 2
    }

    func process(_ sampleBuffer: CMSampleBuffer, aspectRatio: CGFloat) -> TrackingResult? {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return nil }
        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, options: [:])
        do {
            try handler.perform([request])
        } catch {
            return nil
        }

        guard let observations = request.results, !observations.isEmpty else {
            lock.lock()
            trackedWrist = nil
            lock.unlock()
            return nil
        }

        let chosen = chooseHand(from: observations)
        return makeResult(from: chosen, aspectRatio: aspectRatio)
    }

    func reset() {
        lock.lock()
        trackedWrist = nil
        lock.unlock()
    }

    private func chooseHand(from observations: [VNHumanHandPoseObservation]) -> VNHumanHandPoseObservation {
        lock.lock()
        let tracked = trackedWrist
        lock.unlock()

        guard let tracked, observations.count > 1 else {
            return observations[0]
        }

        var best = observations[0]
        var bestDist = CGFloat.greatestFiniteMagnitude
        for obs in observations {
            if let wrist = try? obs.recognizedPoint(.wrist), wrist.confidence > 0 {
                let d = hypot(wrist.location.x - tracked.x, wrist.location.y - tracked.y)
                if d < bestDist {
                    bestDist = d
                    best = obs
                }
            }
        }
        return best
    }

    private func makeResult(from observation: VNHumanHandPoseObservation, aspectRatio: CGFloat) -> TrackingResult? {
        let timestamp = ProcessInfo.processInfo.systemUptime
        var gestureLandmarks: [JointName: HandLandmark] = [:]
        var rawPositions: [JointName: CGPoint] = [:]

        let mapping: [(JointName, VNHumanHandPoseObservation.JointName)] = [
            (.wrist, .wrist),
            (.thumbCMC, .thumbCMC), (.thumbMP, .thumbMP), (.thumbIP, .thumbIP), (.thumbTip, .thumbTip),
            (.indexMCP, .indexMCP), (.indexPIP, .indexPIP), (.indexDIP, .indexDIP), (.indexTip, .indexTip),
            (.middleMCP, .middleMCP), (.middlePIP, .middlePIP), (.middleDIP, .middleDIP), (.middleTip, .middleTip),
            (.ringMCP, .ringMCP), (.ringPIP, .ringPIP), (.ringDIP, .ringDIP), (.ringTip, .ringTip),
            (.littleMCP, .littleMCP), (.littlePIP, .littlePIP), (.littleDIP, .littleDIP), (.littleTip, .littleTip),
        ]

        for (ours, vision) in mapping {
            guard let point = try? observation.recognizedPoint(vision) else { continue }
            rawPositions[ours] = point.location
            // For gestures: flip x so mirrored preview and gesture directions agree
            gestureLandmarks[ours] = HandLandmark(
                position: CGPoint(x: 1 - point.location.x, y: point.location.y),
                confidence: point.confidence
            )
        }

        guard !gestureLandmarks.isEmpty else { return nil }

        // Update tracked wrist (use raw, unflipped position for hand continuity)
        if let rawWrist = rawPositions[.wrist] {
            lock.lock()
            trackedWrist = rawWrist
            lock.unlock()
        }

        let snapshot = HandSnapshot(landmarks: gestureLandmarks, timestamp: timestamp, aspectRatio: aspectRatio)
        return TrackingResult(snapshot: snapshot, rawPositions: rawPositions)
    }
}
