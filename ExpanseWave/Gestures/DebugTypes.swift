import Foundation

struct DebugInfo: Sendable {
    var handShape: String = "None"
    var openness: CGFloat?
    var wristSpeed: CGFloat?
    var activeGesture: String?
    var gestureCount: Int?
    var lastResetReason: String?
    var confidence: Float?
    var lastSaveResult: String?
}
