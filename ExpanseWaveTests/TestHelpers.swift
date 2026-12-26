import CoreGraphics
import Foundation
@testable import ExpanseWave

// MARK: - Snapshot builders for tests

enum TestHelpers {
    static let defaultAspectRatio: CGFloat = 16.0 / 9.0

    // Base hand with all 21 joints at plausible positions.
    // Palm size (wrist-to-middleMCP) ≈ 0.2 frame height.
    static func baseHand(
        at time: TimeInterval,
        wristX: CGFloat = 0.5,
        wristY: CGFloat = 0.3,
        aspectRatio: CGFloat = defaultAspectRatio
    ) -> HandSnapshot {
        var landmarks: [JointName: HandLandmark] = [:]

        let positions: [JointName: CGPoint] = [
            .wrist: CGPoint(x: wristX, y: wristY),
            .thumbCMC: CGPoint(x: wristX - 0.08, y: wristY + 0.08),
            .thumbMP: CGPoint(x: wristX - 0.14, y: wristY + 0.14),
            .thumbIP: CGPoint(x: wristX - 0.19, y: wristY + 0.19),
            .thumbTip: CGPoint(x: wristX - 0.22, y: wristY + 0.25),
            .indexMCP: CGPoint(x: wristX - 0.06, y: wristY + 0.17),
            .indexPIP: CGPoint(x: wristX - 0.06, y: wristY + 0.25),
            .indexDIP: CGPoint(x: wristX - 0.06, y: wristY + 0.30),
            .indexTip: CGPoint(x: wristX - 0.06, y: wristY + 0.36),
            .middleMCP: CGPoint(x: wristX, y: wristY + 0.20),
            .middlePIP: CGPoint(x: wristX, y: wristY + 0.28),
            .middleDIP: CGPoint(x: wristX, y: wristY + 0.33),
            .middleTip: CGPoint(x: wristX, y: wristY + 0.39),
            .ringMCP: CGPoint(x: wristX + 0.06, y: wristY + 0.18),
            .ringPIP: CGPoint(x: wristX + 0.06, y: wristY + 0.25),
            .ringDIP: CGPoint(x: wristX + 0.06, y: wristY + 0.30),
            .ringTip: CGPoint(x: wristX + 0.06, y: wristY + 0.36),
            .littleMCP: CGPoint(x: wristX + 0.11, y: wristY + 0.15),
            .littlePIP: CGPoint(x: wristX + 0.11, y: wristY + 0.21),
            .littleDIP: CGPoint(x: wristX + 0.11, y: wristY + 0.25),
            .littleTip: CGPoint(x: wristX + 0.11, y: wristY + 0.28),
        ]

        for (joint, pos) in positions {
            landmarks[joint] = HandLandmark(position: pos, confidence: 1.0)
        }

        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: aspectRatio)
    }

    // Open hand: all four fingers fully extended away from palm center.
    static func openHand(at time: TimeInterval, wristX: CGFloat = 0.5, wristY: CGFloat = 0.3) -> HandSnapshot {
        let snapshot = baseHand(at: time, wristX: wristX, wristY: wristY)
        var landmarks = snapshot.landmarks
        landmarks[.indexTip] = HandLandmark(
            position: CGPoint(x: wristX - 0.08, y: wristY + 0.44), confidence: 1.0)
        landmarks[.middleTip] = HandLandmark(
            position: CGPoint(x: wristX, y: wristY + 0.47), confidence: 1.0)
        landmarks[.ringTip] = HandLandmark(
            position: CGPoint(x: wristX + 0.08, y: wristY + 0.44), confidence: 1.0)
        landmarks[.littleTip] = HandLandmark(
            position: CGPoint(x: wristX + 0.14, y: wristY + 0.39), confidence: 1.0)
        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: snapshot.aspectRatio)
    }

    // Fist: fingertips curl back roughly to knuckle distance from wrist.
    static func fistHand(at time: TimeInterval, wristX: CGFloat = 0.5, wristY: CGFloat = 0.3) -> HandSnapshot {
        var landmarks: [JointName: HandLandmark] = [:]

        let positions: [JointName: CGPoint] = [
            .wrist: CGPoint(x: wristX, y: wristY),
            .thumbCMC: CGPoint(x: wristX - 0.08, y: wristY + 0.08),
            .thumbMP: CGPoint(x: wristX - 0.11, y: wristY + 0.11),
            .thumbIP: CGPoint(x: wristX - 0.08, y: wristY + 0.14),
            .thumbTip: CGPoint(x: wristX - 0.05, y: wristY + 0.12),
            .indexMCP: CGPoint(x: wristX - 0.06, y: wristY + 0.17),
            .indexPIP: CGPoint(x: wristX - 0.06, y: wristY + 0.20),
            .indexDIP: CGPoint(x: wristX - 0.03, y: wristY + 0.18),
            .indexTip: CGPoint(x: wristX, y: wristY + 0.15),
            .middleMCP: CGPoint(x: wristX, y: wristY + 0.20),
            .middlePIP: CGPoint(x: wristX, y: wristY + 0.23),
            .middleDIP: CGPoint(x: wristX + 0.03, y: wristY + 0.20),
            .middleTip: CGPoint(x: wristX + 0.03, y: wristY + 0.17),
            .ringMCP: CGPoint(x: wristX + 0.06, y: wristY + 0.18),
            .ringPIP: CGPoint(x: wristX + 0.06, y: wristY + 0.21),
            .ringDIP: CGPoint(x: wristX + 0.06, y: wristY + 0.18),
            .ringTip: CGPoint(x: wristX + 0.06, y: wristY + 0.15),
            .littleMCP: CGPoint(x: wristX + 0.11, y: wristY + 0.15),
            .littlePIP: CGPoint(x: wristX + 0.09, y: wristY + 0.18),
            .littleDIP: CGPoint(x: wristX + 0.09, y: wristY + 0.15),
            .littleTip: CGPoint(x: wristX + 0.09, y: wristY + 0.12),
        ]

        for (joint, pos) in positions {
            landmarks[joint] = HandLandmark(position: pos, confidence: 1.0)
        }

        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: defaultAspectRatio)
    }

    // Pointing: index finger extended, other three curled.
    static func pointingHand(
        at time: TimeInterval,
        wristX: CGFloat = 0.5,
        wristY: CGFloat = 0.3,
        indexTipY: CGFloat? = nil
    ) -> HandSnapshot {
        var landmarks: [JointName: HandLandmark] = [:]

        let positions: [JointName: CGPoint] = [
            .wrist: CGPoint(x: wristX, y: wristY),
            .thumbCMC: CGPoint(x: wristX - 0.08, y: wristY + 0.08),
            .thumbMP: CGPoint(x: wristX - 0.11, y: wristY + 0.11),
            .thumbIP: CGPoint(x: wristX - 0.08, y: wristY + 0.14),
            .thumbTip: CGPoint(x: wristX - 0.05, y: wristY + 0.12),
            .indexMCP: CGPoint(x: wristX - 0.03, y: wristY + 0.17),
            .indexPIP: CGPoint(x: wristX - 0.03, y: wristY + 0.25),
            .indexDIP: CGPoint(x: wristX - 0.03, y: wristY + 0.30),
            .indexTip: CGPoint(x: wristX - 0.03, y: indexTipY ?? (wristY + 0.36)),
            .middleMCP: CGPoint(x: wristX, y: wristY + 0.20),
            .middlePIP: CGPoint(x: wristX, y: wristY + 0.23),
            .middleDIP: CGPoint(x: wristX + 0.03, y: wristY + 0.20),
            .middleTip: CGPoint(x: wristX + 0.03, y: wristY + 0.17),
            .ringMCP: CGPoint(x: wristX + 0.03, y: wristY + 0.18),
            .ringPIP: CGPoint(x: wristX + 0.03, y: wristY + 0.21),
            .ringDIP: CGPoint(x: wristX + 0.03, y: wristY + 0.18),
            .ringTip: CGPoint(x: wristX + 0.03, y: wristY + 0.15),
            .littleMCP: CGPoint(x: wristX + 0.06, y: wristY + 0.15),
            .littlePIP: CGPoint(x: wristX + 0.06, y: wristY + 0.18),
            .littleDIP: CGPoint(x: wristX + 0.06, y: wristY + 0.15),
            .littleTip: CGPoint(x: wristX + 0.06, y: wristY + 0.12),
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

    // Open hand with two blurred fingertips (low confidence on ring and little tips)
    static func openHandWithBlurredTips(
        at time: TimeInterval,
        wristX: CGFloat = 0.5,
        wristY: CGFloat = 0.3
    ) -> HandSnapshot {
        let snapshot = baseHand(at: time, wristX: wristX, wristY: wristY)
        var landmarks = snapshot.landmarks
        // Ring and little tips get low confidence
        if let ring = landmarks[.ringTip] {
            landmarks[.ringTip] = HandLandmark(position: ring.position, confidence: 0.1)
        }
        if let little = landmarks[.littleTip] {
            landmarks[.littleTip] = HandLandmark(position: little.position, confidence: 0.1)
        }
        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: snapshot.aspectRatio)
    }

    // Open hand with ring/little fingers loosely bent (between extended and curled thresholds)
    static func openHandWithLooselyBentFingers(
        at time: TimeInterval,
        wristX: CGFloat = 0.5,
        wristY: CGFloat = 0.3
    ) -> HandSnapshot {
        let snapshot = baseHand(at: time, wristX: wristX, wristY: wristY)
        var landmarks = snapshot.landmarks
        // Position ring and little tips closer (in the unknown zone between extended and curled)
        landmarks[.ringTip] = HandLandmark(
            position: CGPoint(x: wristX + 0.06, y: wristY + 0.24), confidence: 1.0)
        landmarks[.littleTip] = HandLandmark(
            position: CGPoint(x: wristX + 0.11, y: wristY + 0.20), confidence: 1.0)
        return HandSnapshot(landmarks: landmarks, timestamp: time, aspectRatio: snapshot.aspectRatio)
    }

    // Simple seeded PRNG for deterministic test jitter
    struct SeededRNG: RandomNumberGenerator {
        private var state: UInt64
        init(seed: UInt64) { state = seed }
        mutating func next() -> UInt64 {
            state &+= 0x9E3779B97F4A7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
            z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
            return z ^ (z >> 31)
        }
    }

    // Circle sequence with seeded random jitter added to the tip position
    static func circleSequenceWithJitter(
        center: CGPoint = CGPoint(x: 0.47, y: 0.66),
        radius: CGFloat = 0.05,
        startTime: TimeInterval = 0,
        duration: TimeInterval = 1.5,
        steps: Int = 30,
        degrees: CGFloat = 360,
        clockwise: Bool = true,
        jitterAmount: CGFloat = 0.008,
        seed: UInt64 = 42
    ) -> [HandSnapshot] {
        var rng = SeededRNG(seed: seed)
        var snapshots: [HandSnapshot] = []
        let direction: CGFloat = clockwise ? 1.0 : -1.0

        for i in 0..<steps {
            let fraction = CGFloat(i) / CGFloat(steps - 1)
            let angle = direction * fraction * degrees * .pi / 180
            let jx = CGFloat(Int.random(in: -1000...1000, using: &rng)) / 1000.0 * jitterAmount
            let jy = CGFloat(Int.random(in: -1000...1000, using: &rng)) / 1000.0 * jitterAmount
            let tipX = center.x + (radius / defaultAspectRatio) * cos(angle) + jx
            let tipY = center.y + radius * sin(angle) + jy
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

    // Generate a sequence simulating hand moving in a circle for the undo gesture.
    // The radius is in corrected-coordinate space, so we divide x by aspectRatio
    // to produce a true circle after the HandSnapshot correction is applied.
    static func circleSequence(
        center: CGPoint = CGPoint(x: 0.47, y: 0.66),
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
