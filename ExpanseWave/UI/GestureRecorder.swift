#if DEBUG
import Foundation

struct RecordedFrame: Codable {
    let timestamp: TimeInterval
    let landmarks: [String: LandmarkPoint]

    struct LandmarkPoint: Codable {
        let x: CGFloat
        let y: CGFloat
        let confidence: Float
    }
}

struct GestureRecording: Codable {
    let gesture: String
    let aspectRatio: CGFloat
    let frames: [RecordedFrame]
}

final class GestureRecorder: @unchecked Sendable {
    private let lock = NSLock()
    private var frames: [RecordedFrame] = []
    private var gestureName: String?
    private var aspectRatio: CGFloat = 16.0 / 9.0
    private var _isRecording = false

    var isRecording: Bool {
        lock.lock()
        defer { lock.unlock() }
        return _isRecording
    }

    func start(gesture: String, aspectRatio: CGFloat) {
        lock.lock()
        frames = []
        gestureName = gesture
        self.aspectRatio = aspectRatio
        _isRecording = true
        lock.unlock()
    }

    func stop() -> (path: String?, error: String?) {
        lock.lock()
        _isRecording = false
        let captured = frames
        let name = gestureName
        let aspect = aspectRatio
        frames = []
        gestureName = nil
        lock.unlock()

        guard !captured.isEmpty, let name else { return (nil, nil) }

        let recording = GestureRecording(gesture: name, aspectRatio: aspect, frames: captured)
        let encoder = JSONEncoder()
        encoder.outputFormatting = .prettyPrinted

        do {
            let data = try encoder.encode(recording)
            let dir = Self.recordingsDirectory
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let fileName = "\(name)_\(Int(Date().timeIntervalSince1970)).json"
            let url = dir.appendingPathComponent(fileName)
            try data.write(to: url)
            return ("Saved: \(url.path)", nil)
        } catch {
            return (nil, error.localizedDescription)
        }
    }

    nonisolated func record(_ snapshot: HandSnapshot) {
        lock.lock()
        defer { lock.unlock() }
        guard _isRecording else { return }
        var points: [String: RecordedFrame.LandmarkPoint] = [:]
        for (joint, lm) in snapshot.landmarks {
            points[joint.rawValue] = RecordedFrame.LandmarkPoint(
                x: lm.position.x, y: lm.position.y, confidence: lm.confidence
            )
        }
        frames.append(RecordedFrame(timestamp: snapshot.timestamp, landmarks: points))
    }

    private static var recordingsDirectory: URL {
        let source = URL(fileURLWithPath: #filePath)
        let root = source
            .deletingLastPathComponent()
            .deletingLastPathComponent()
            .deletingLastPathComponent()
        return root.appendingPathComponent("Recordings")
    }
}
#endif
