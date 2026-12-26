import Foundation

nonisolated enum HandAnalysis {
    // Average distance of the four fingertips to the palm center, normalized by palm size.
    // The palm center is approximated as the midpoint of wrist and middleMCP.
    // Rule 3: low-confidence fingertips are treated as closed (distance 0), not as lost.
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
        for tip in tips {
            if let pos = snapshot.position(of: tip) {
                totalDist += hypot(pos.x - palmCenter.x, pos.y - palmCenter.y)
            }
            // Low-confidence tips contribute 0 (treated as curled/closed)
        }
        return (totalDist / CGFloat(tips.count)) / palm
    }

    enum HandState {
        case open, closed, indeterminate
    }

    static func handState(_ snapshot: HandSnapshot) -> HandState {
        guard let openness = handOpenness(snapshot) else { return .indeterminate }
        if openness >= GestureConfig.handOpenThreshold { return .open }
        if openness <= GestureConfig.handClosedThreshold { return .closed }
        return .indeterminate
    }

    // Check if a finger is extended by comparing tip-to-wrist vs mcp-to-wrist
    static func isFingerExtended(
        _ snapshot: HandSnapshot,
        tip: JointName,
        mcp: JointName
    ) -> Bool {
        guard let wrist = snapshot.position(of: .wrist),
              let tipPos = snapshot.position(of: tip),
              let mcpPos = snapshot.position(of: mcp),
              let palm = snapshot.palmSize(), palm > 0 else { return false }

        let tipDist = hypot(tipPos.x - wrist.x, tipPos.y - wrist.y)
        let mcpDist = hypot(mcpPos.x - wrist.x, mcpPos.y - wrist.y)
        guard mcpDist > 0 else { return false }
        return (tipDist / mcpDist) >= GestureConfig.fingerExtendedMinRatio
    }

    // Count of extended fingers (index, middle, ring, little — not thumb)
    static func extendedFingerCount(_ snapshot: HandSnapshot) -> Int {
        let fingers: [(tip: JointName, mcp: JointName)] = [
            (.indexTip, .indexMCP),
            (.middleTip, .middleMCP),
            (.ringTip, .ringMCP),
            (.littleTip, .littleMCP),
        ]
        return fingers.count { isFingerExtended(snapshot, tip: $0.tip, mcp: $0.mcp) }
    }

    static func isRelaxedOpenHand(_ snapshot: HandSnapshot) -> Bool {
        extendedFingerCount(snapshot) >= GestureConfig.minExtendedFingers
    }

    static func isPointingHand(_ snapshot: HandSnapshot) -> Bool {
        let indexExtended = isFingerExtended(snapshot, tip: .indexTip, mcp: .indexMCP)
        let othersExtended = [
            isFingerExtended(snapshot, tip: .middleTip, mcp: .middleMCP),
            isFingerExtended(snapshot, tip: .ringTip, mcp: .ringMCP),
            isFingerExtended(snapshot, tip: .littleTip, mcp: .littleMCP),
        ].filter { $0 }.count
        return indexExtended && othersExtended <= 1
    }

    // Wrist speed normalized by palm size, in units per second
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

    static func isWristStill(current: HandSnapshot, previous: HandSnapshot) -> Bool {
        guard let speed = wristSpeed(current: current, previous: previous) else {
            return true
        }
        return speed < GestureConfig.wristStillMaxSpeed
    }
}
