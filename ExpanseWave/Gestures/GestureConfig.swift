import Foundation

nonisolated enum GestureConfig {
    // MARK: - Confidence
    static let minConfidence: Float = 0.3

    // MARK: - Timing
    static let doubleMotionWindow: TimeInterval = 1.0
    static let openCloseWindow: TimeInterval = 1.5
    static let holdStillDuration: TimeInterval = 0.25
    static let cooldownDuration: TimeInterval = 0.8
    static let circleTimeout: TimeInterval = 2.0
    static let handLostTimeout: TimeInterval = 0.5
    static let dropoutTolerance: TimeInterval = 0.2

    // MARK: - Open/close thresholds (ratio of avg fingertip-to-palm-center distance to palm size)
    static let handOpenThreshold: CGFloat = 1.1
    static let handClosedThreshold: CGFloat = 0.6

    // MARK: - Swipe
    static let swipeMinSpeed: CGFloat = 1.5
    static let swipeMinDistance: CGFloat = 0.4
    static let returnStrokeIgnoreRatio: CGFloat = 0.5

    // MARK: - Tap
    static let tapMinFlickSpeed: CGFloat = 1.0
    static let tapMaxHorizontalRatio: CGFloat = 0.5
    static let tapMinVerticalDistance: CGFloat = 0.1

    // MARK: - Circle
    static let circleMinDegrees: CGFloat = 330.0
    static let circleMinRadius: CGFloat = 0.15
    static let circleMaxAngleJitter: CGFloat = 90.0

    // MARK: - Wrist stillness (ratio to palm size per second)
    static let wristStillMaxSpeed: CGFloat = 0.5
    static let wristMovingMinSpeed: CGFloat = 0.3

    // MARK: - Hand shape
    static let fingerExtendedMinRatio: CGFloat = 0.55
    static let minExtendedFingers: Int = 3

    // MARK: - Smoothing
    static let smoothingFactor: CGFloat = 0.4
}
