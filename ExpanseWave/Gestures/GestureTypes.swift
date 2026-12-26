import Foundation

enum GestureCommand: String, Sendable {
    case expand = "Expand"
    case makeSmaller = "Smaller"
    case alignLeft = "Left"
    case alignRight = "Right"
    case moveToMonitor = "Monitor"
    case undo = "Undo"
}

struct GestureProgress: Sendable {
    let command: GestureCommand
    let step: Int
    let total: Int

    var label: String {
        if step >= total {
            return command.rawValue
        }
        return "\(command.rawValue) \(step)/\(total)"
    }
}

struct GestureEvent: Sendable {
    let command: GestureCommand
    let timestamp: TimeInterval
}

nonisolated protocol GestureRecognizing: AnyObject, Sendable {
    func process(_ snapshot: HandSnapshot) -> GestureRecognizerOutput
    func reset()
}

struct GestureRecognizerOutput: Sendable {
    let event: GestureEvent?
    let progress: GestureProgress?
    let isActive: Bool
}
