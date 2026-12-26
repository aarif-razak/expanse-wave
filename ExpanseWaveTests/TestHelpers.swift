import CoreGraphics
import Foundation
@testable import ExpanseWave

// MARK: - Snapshot builders for tests

enum TestHelpers {
    static let defaultAspectRatio: CGFloat = 16.0 / 9.0

    // Base hand with all 21 joints at plausible positions
    // Wrist at center-bottom, fingers extending upward
    static func baseHand(
        at time: TimeInterval,
        wristX: CGFloat = 0.5,
        wristY: CGFloat = 0.3,
        aspectRatio: CGFloat = defaultAspectRatio
    ) -> HandSnapshot {
        var landmarks: [JointName: HandLandmark] = [:]

        let positions: [JointName: CGPoint] = [
            .wrist: CGPoint(x: wristX, y: wristY),
            .thumbCMC: CGPoint(x: wristX - 0.03, y: wristY + 0.03),
            .thumbMP: CGPoint(x: wristX - 0.05, y: wristY + 0.05),
            .thumbIP: CGPoint(x: wristX - 0.07, y: wristY + 0.07),
            .thumbTip: CGPoint(x: wristX - 0.08, y: wristY + 0.09),
            .indexMCP: CGPoint(x: wristX - 0.02, y: wristY + 0.06),
            .indexPIP: CGPoint(x: wristX - 0.02, y: wristY + 0.09),
            .indexDIP: CGPoint(x: wristX - 0.02, y: wristY + 0.11),
            .indexTip: CGPoint(x: wristX - 0.02, y: wristY + 0.13),
            .middleMCP: CGPoint(x: wristX, y: wristY + 0.07),
            .middlePIP: CGPoint(x: wristX, y: wristY + 0.10),
            .middleDIP: CGPoint(x: wristX, y: wristY + 0.12),
            .middleTip: CGPoint(x: wristX, y: wristY + 0.14),
            .ringMCP: CGPoint(x: wristX + 0.02, y: wristY + 0.065),
            .ringPIP: CGPoint(x: wristX + 0.02, y: wristY + 0.09),
            .ringDIP: CGPoint(x: wristX + 0.02, y: wristY + 0.11),
            .ringTip: CGPoint(x: wristX + 0.02, y: wristY + 0.13),
            .littleMCP: CGPoint(x: wristX + 0.04, y: wristY + 0.055),
            .littlePIP: CGPoint(x: wristX + 0.04, y: wristY + 0.075),
            .littleDIP: CGPoint(x: wristX + 0.04, y: wristY + 0.09),
            .littleTip: CGPoint(x: wristX + 0.04, y: wristY + 0.10),
        ]

        for (joint, pos) in positions {
            landmarks[joint] = HandLandmark(position: pos, confidence: 1.0)
        }

        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: aspectRatio)
    }

    // Open hand: all four fingers fully extended away from palm center.
    // The palm center is midpoint of wrist and middleMCP.
    // Fingertips need to be far from palm center relative to palm size (> handOpenThreshold).
    static func openHand(at time: TimeInterval, wristX: CGFloat = 0.5, wristY: CGFloat = 0.3) -> HandSnapshot {
        var snapshot = baseHand(at: time, wristX: wristX, wristY: wristY)
        var landmarks = snapshot.landmarks
        // Push all fingertips far from palm center
        landmarks[.indexTip] = HandLandmark(
            position: CGPoint(x: wristX - 0.03, y: wristY + 0.16), confidence: 1.0)
        landmarks[.middleTip] = HandLandmark(
            position: CGPoint(x: wristX, y: wristY + 0.17), confidence: 1.0)
        landmarks[.ringTip] = HandLandmark(
            position: CGPoint(x: wristX + 0.03, y: wristY + 0.16), confidence: 1.0)
        landmarks[.littleTip] = HandLandmark(
            position: CGPoint(x: wristX + 0.05, y: wristY + 0.14), confidence: 1.0)
        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: snapshot.aspectRatio)
    }

    // Fist/closed hand: all four fingertips curled close to palm center.
    static func fistHand(at time: TimeInterval, wristX: CGFloat = 0.5, wristY: CGFloat = 0.3) -> HandSnapshot {
        var landmarks: [JointName: HandLandmark] = [:]

        // Palm center will be midpoint of wrist(wristX, wristY) and middleMCP
        let middleMCPY = wristY + 0.07
        let positions: [JointName: CGPoint] = [
            .wrist: CGPoint(x: wristX, y: wristY),
            .thumbCMC: CGPoint(x: wristX - 0.03, y: wristY + 0.03),
            .thumbMP: CGPoint(x: wristX - 0.04, y: wristY + 0.04),
            .thumbIP: CGPoint(x: wristX - 0.03, y: wristY + 0.03),
            .thumbTip: CGPoint(x: wristX - 0.02, y: wristY + 0.02),
            .indexMCP: CGPoint(x: wristX - 0.02, y: wristY + 0.06),
            .indexPIP: CGPoint(x: wristX - 0.02, y: wristY + 0.05),
            .indexDIP: CGPoint(x: wristX - 0.01, y: wristY + 0.04),
            .indexTip: CGPoint(x: wristX - 0.01, y: wristY + 0.03),
            .middleMCP: CGPoint(x: wristX, y: middleMCPY),
            .middlePIP: CGPoint(x: wristX, y: wristY + 0.05),
            .middleDIP: CGPoint(x: wristX, y: wristY + 0.04),
            .middleTip: CGPoint(x: wristX, y: wristY + 0.03),
            .ringMCP: CGPoint(x: wristX + 0.02, y: wristY + 0.065),
            .ringPIP: CGPoint(x: wristX + 0.02, y: wristY + 0.05),
            .ringDIP: CGPoint(x: wristX + 0.01, y: wristY + 0.04),
            .ringTip: CGPoint(x: wristX + 0.01, y: wristY + 0.03),
            .littleMCP: CGPoint(x: wristX + 0.04, y: wristY + 0.055),
            .littlePIP: CGPoint(x: wristX + 0.03, y: wristY + 0.045),
            .littleDIP: CGPoint(x: wristX + 0.02, y: wristY + 0.035),
            .littleTip: CGPoint(x: wristX + 0.02, y: wristY + 0.025),
        ]

        for (joint, pos) in positions {
            landmarks[joint] = HandLandmark(position: pos, confidence: 1.0)
        }

        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: defaultAspectRatio)
    }

    // Pointing hand: only index extended, others curled back toward palm
    static func pointingHand(
        at time: TimeInterval,
        wristX: CGFloat = 0.5,
        wristY: CGFloat = 0.3,
        indexTipY: CGFloat? = nil
    ) -> HandSnapshot {
        var landmarks: [JointName: HandLandmark] = [:]

        // Curled fingers: tips fold back toward wrist (same x, low y)
        let positions: [JointName: CGPoint] = [
            .wrist: CGPoint(x: wristX, y: wristY),
            .thumbCMC: CGPoint(x: wristX - 0.03, y: wristY + 0.03),
            .thumbMP: CGPoint(x: wristX - 0.04, y: wristY + 0.04),
            .thumbIP: CGPoint(x: wristX - 0.03, y: wristY + 0.03),
            .thumbTip: CGPoint(x: wristX - 0.02, y: wristY + 0.02),
            .indexMCP: CGPoint(x: wristX - 0.01, y: wristY + 0.06),
            .indexPIP: CGPoint(x: wristX - 0.01, y: wristY + 0.09),
            .indexDIP: CGPoint(x: wristX - 0.01, y: wristY + 0.11),
            .indexTip: CGPoint(x: wristX - 0.01, y: indexTipY ?? (wristY + 0.13)),
            .middleMCP: CGPoint(x: wristX, y: wristY + 0.07),
            .middlePIP: CGPoint(x: wristX, y: wristY + 0.05),
            .middleDIP: CGPoint(x: wristX, y: wristY + 0.03),
            .middleTip: CGPoint(x: wristX, y: wristY + 0.02),
            .ringMCP: CGPoint(x: wristX + 0.01, y: wristY + 0.065),
            .ringPIP: CGPoint(x: wristX + 0.01, y: wristY + 0.045),
            .ringDIP: CGPoint(x: wristX, y: wristY + 0.03),
            .ringTip: CGPoint(x: wristX, y: wristY + 0.02),
            .littleMCP: CGPoint(x: wristX + 0.02, y: wristY + 0.055),
            .littlePIP: CGPoint(x: wristX + 0.01, y: wristY + 0.04),
            .littleDIP: CGPoint(x: wristX, y: wristY + 0.03),
            .littleTip: CGPoint(x: wristX, y: wristY + 0.02),
        ]

        for (joint, pos) in positions {
            landmarks[joint] = HandLandmark(position: pos, confidence: 1.0)
        }

        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: defaultAspectRatio)
    }

    // Relaxed open hand for swipes — all 4 fingers extended, thumb can be tucked
    static func relaxedOpenHand(
        at time: TimeInterval,
        wristX: CGFloat = 0.5,
        wristY: CGFloat = 0.3
    ) -> HandSnapshot {
        // The baseHand already has all fingers extended
        baseHand(at: time, wristX: wristX, wristY: wristY)
    }

    // Generate a sequence simulating hand moving in a circle for the undo gesture.
    // The radius is in corrected-coordinate space, so we divide x by aspectRatio
    // to produce a true circle after the HandSnapshot correction is applied.
    static func circleSequence(
        center: CGPoint = CGPoint(x: 0.5, y: 0.4),
        radius: CGFloat = 0.05,
        startTime: TimeInterval = 0,
        duration: TimeInterval = 1.5,
        steps: Int = 30,
        degrees: CGFloat = 360,
        clockwise: Bool = true
    ) -> [HandSnapshot] {
        var snapshots: [HandSnapshot] = []
        let direction: CGFloat = clockwise ? 1.0 : -1.0

        for i in 0..<steps {
            let fraction = CGFloat(i) / CGFloat(steps - 1)
            let angle = direction * fraction * degrees * .pi / 180
            // Use radius / aspectRatio in x so that after correction the path is circular
            let tipX = center.x + (radius / defaultAspectRatio) * cos(angle)
            let tipY = center.y + radius * sin(angle)
            let time = startTime + duration * Double(fraction)

            let snapshot = pointingHand(at: time, indexTipY: nil)
            var landmarks = snapshot.landmarks

            landmarks[.indexTip] = HandLandmark(
                position: CGPoint(x: tipX, y: tipY),
                confidence: 1.0
            )

            snapshots.append(HandSnapshot(
                landmarks: landmarks,
                timestamp: time,
                aspectRatio: defaultAspectRatio
            ))
        }
        return snapshots
    }
}
