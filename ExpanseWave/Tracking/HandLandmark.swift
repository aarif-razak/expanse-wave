import Foundation

enum JointName: String, CaseIterable, Sendable {
    case wrist
    case thumbCMC, thumbMP, thumbIP, thumbTip
    case indexMCP, indexPIP, indexDIP, indexTip
    case middleMCP, middlePIP, middleDIP, middleTip
    case ringMCP, ringPIP, ringDIP, ringTip
    case littleMCP, littlePIP, littleDIP, littleTip
}

struct HandLandmark: Sendable {
    let position: CGPoint
    let confidence: Float
}

struct HandSnapshot: Sendable {
    let landmarks: [JointName: HandLandmark]
    let timestamp: TimeInterval
    let aspectRatio: CGFloat

    func position(of joint: JointName) -> CGPoint? {
        guard let lm = landmarks[joint], lm.confidence > GestureConfig.minConfidence else {
            return nil
        }
        return corrected(lm.position)
    }

    func palmSize() -> CGFloat? {
        guard let wrist = position(of: .wrist),
              let middleMCP = position(of: .middleMCP) else { return nil }
        return hypot(middleMCP.x - wrist.x, middleMCP.y - wrist.y)
    }

    // Correct for aspect ratio so distances are uniform
    private func corrected(_ point: CGPoint) -> CGPoint {
        CGPoint(x: point.x * aspectRatio, y: point.y)
    }
}
