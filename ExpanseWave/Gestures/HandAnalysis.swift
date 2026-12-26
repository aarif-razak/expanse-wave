import Foundation

nonisolated enum HandAnalysis {
    private static let fourFingers: [(tip: JointName, mcp: JointName)] = [
        (.indexTip, .indexMCP),
        (.middleTip, .middleMCP),
        (.ringTip, .ringMCP),
        (.littleTip, .littleMCP),
    ]

    // Rule 3: count fingertips with confidence above threshold.
    static func visibleFingertipCount(_ snapshot: HandSnapshot) -> Int {
        let tips: [JointName] = [.indexTip, .middleTip, .ringTip, .littleTip]
        return tips.count { snapshot.position(of: $0) != nil }
    }

    // Rule 4: average distance from four fingertips to palm center, divided by palm size.
    // Returns nil if fewer than 3 fingertips are visible (rule 3).
    static func handOpenness(_ snapshot: HandSnapshot) -> CGFloat? {
        guard let wrist = snapshot.position(of: .wrist),
              let middleMCP = snapshot.position(of: .middleMCP),
              let palm = snapshot.palmSize(), palm > 0 else { return nil }

        let palmCenter = CGPoint(
            x: (wrist.x + middleMCP.x) / 2,
            y: (wrist.y + middleMCP.y) / 2
        )

        let tips: [JointName] = [.indexTip, .middleTip, .ringTip, .littleTip]
        var totalDist: CGFloat = 0
        var count = 0
        for tip in tips {
            if let pos = snapshot.position(of: tip) {
                totalDist += hypot(pos.x - palmCenter.x, pos.y - palmCenter.y)
                count += 1
            }
        }
        guard count >= GestureConfig.minVisibleFingertips else { return nil }
        return (totalDist / CGFloat(count)) / palm
    }

    enum HandState {
        case open, closed, unknown
    }

    static func handState(_ snapshot: HandSnapshot) -> HandState {
        guard let openness = handOpenness(snapshot) else { return .unknown }
        if openness >= GestureConfig.openThreshold { return .open }
        if openness <= GestureConfig.closedThreshold { return .closed }
        return .unknown
    }

    enum FingerState {
        case extended, curled, unknown
    }

    static func fingerState(
        _ snapshot: HandSnapshot,
        tip: JointName,
        mcp: JointName
    ) -> FingerState {
        guard let wrist = snapshot.position(of: .wrist),
              let mcpPos = snapshot.position(of: mcp) else { return .unknown }

        let mcpDist = hypot(mcpPos.x - wrist.x, mcpPos.y - wrist.y)
        guard mcpDist > 0 else { return .unknown }

        guard let tipPos = snapshot.position(of: tip) else { return .unknown }
        let ratio = hypot(tipPos.x - wrist.x, tipPos.y - wrist.y) / mcpDist
        if ratio >= GestureConfig.fingerExtendedMinRatio { return .extended }
        if ratio <= GestureConfig.fingerCurledMaxRatio { return .curled }
        return .unknown
    }

    // Rule 11: at least 3 of 4 fingers not curled. Unknown counts as not-curled.
    // One extended index with others curled is pointing, not open.
    static func isRelaxedOpenHand(_ snapshot: HandSnapshot) -> Bool {
        let states = fourFingers.map { fingerState(snapshot, tip: $0.tip, mcp: $0.mcp) }
        let notCurled = states.count { $0 != .curled }
        guard notCurled >= GestureConfig.minExtendedFingers else { return false }
        // Reject if it looks like pointing (index extended, ≥2 others curled)
        let curledCount = states.dropFirst().count { $0 == .curled }
        if states[0] == .extended && curledCount >= GestureConfig.pointingMinCurledFingers {
            return false
        }
        return true
    }

    // Rule 12: index clearly extended (tip ≥1.5× knuckle distance from wrist),
    // at least 2 other fingers clearly curled.
    static func isPointingHand(_ snapshot: HandSnapshot) -> Bool {
        guard let wrist = snapshot.position(of: .wrist),
              let indexMCP = snapshot.position(of: .indexMCP),
              let indexTip = snapshot.position(of: .indexTip) else { return false }

        let mcpDist = hypot(indexMCP.x - wrist.x, indexMCP.y - wrist.y)
        guard mcpDist > 0 else { return false }
        let tipDist = hypot(indexTip.x - wrist.x, indexTip.y - wrist.y)
        guard tipDist / mcpDist >= GestureConfig.pointingIndexMinRatio else { return false }

        let others: [FingerState] = [
            fingerState(snapshot, tip: .middleTip, mcp: .middleMCP),
            fingerState(snapshot, tip: .ringTip, mcp: .ringMCP),
            fingerState(snapshot, tip: .littleTip, mcp: .littleMCP),
        ]
        let curledCount = others.count { $0 == .curled }
        return curledCount >= GestureConfig.pointingMinCurledFingers
    }

    static func wristSpeed(
        current: HandSnapshot,
        previous: HandSnapshot
    ) -> CGFloat? {
        guard let wristNow = current.position(of: .wrist),
              let wristPrev = previous.position(of: .wrist),
              let palm = current.palmSize(), palm > 0 else { return nil }
        let dt = current.timestamp - previous.timestamp
        guard dt > 0 else { return nil }
        let dist = hypot(wristNow.x - wristPrev.x, wristNow.y - wristPrev.y)
        return (dist / palm) / dt
    }
}
