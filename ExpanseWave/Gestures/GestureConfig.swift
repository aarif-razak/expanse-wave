import Foundation

nonisolated enum GestureConfig {
    // MARK: - Confidence (rule 3)
    static let minConfidence: Float = 0.3
    static let minVisibleFingertips = 3

    // MARK: - Timing
    static let cooldownDuration: TimeInterval = 0.8          // rule 9
    static let dropoutTolerance: TimeInterval = 0.2          // rule 10
    static let restMaxTravel: CGFloat = 0.15                 // rule 9: palm lengths in 0.25s
    static let restWindow: TimeInterval = 0.25               // rule 9

    // MARK: - Expand / make smaller (rule 4)
    static let openThreshold: CGFloat = 1.1
    static let closedThreshold: CGFloat = 0.85
    static let expandWindow: TimeInterval = 1.5
    static let expandHoldDuration: TimeInterval = 0.25
    static let makeSmallerOpenFloor: CGFloat = 1.0
    static let makeSmallerClosedCeiling: CGFloat = 0.65
    static let makeSmallerCloseWindow: TimeInterval = 0.4
    static let makeSmallerReopenCeiling: CGFloat = 0.95
    static let makeSmallerHoldDuration: TimeInterval = 0.6
    static let travellingThreshold: CGFloat = 0.35           // palm lengths in 0.25s
    static let travellingWindow: TimeInterval = 0.25

    // MARK: - Swipe (rule 5)
    static let swipeMinDistance: CGFloat = 0.9               // palm lengths for knuckle
    static let swipeWindow: TimeInterval = 0.25
    static let swipeReverseBlockDuration: TimeInterval = 1.5

    // MARK: - Tap (rule 6)
    static let tapMinRise: CGFloat = 0.25                    // palm lengths from lowest
    static let tapRiseLookback: TimeInterval = 0.3
    static let tapMinDrop: CGFloat = 0.12                    // palm lengths before next tap
    static let tapDoubleWindow: TimeInterval = 1.2
    static let tapCircleAreaThreshold: CGFloat = 0.12        // square palm lengths over 0.6s

    // MARK: - Circle (rule 7)
    static let circleMinDuration: TimeInterval = 0.5
    static let circleMaxDuration: TimeInterval = 1.5
    static let circleMinSize: CGFloat = 0.3                  // palm lengths wide and tall
    static let circleMinDegrees: CGFloat = 300.0
    static let circleMinFillRatio: CGFloat = 0.60

    // MARK: - Hand shape (rule 11)
    static let fingerExtendedMinRatio: CGFloat = 1.3
    static let fingerCurledMaxRatio: CGFloat = 1.1
    static let minExtendedFingers: Int = 3
    static let pointingMinCurledFingers: Int = 2

    // MARK: - Pointing (rule 12)
    static let pointingIndexMinRatio: CGFloat = 1.5
    static let pointingHoldDuration: TimeInterval = 0.3
    static let pointingBreakTolerance: TimeInterval = 0.2

    // MARK: - Smoothing
    static let smoothingFactor: CGFloat = 0.6

    // MARK: - Wrist speed
    static let wristSpeedAveragingWindow: TimeInterval = 0.15
}
