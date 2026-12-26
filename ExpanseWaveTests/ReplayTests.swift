import CoreGraphics
import Foundation
import Testing
@testable import ExpanseWave

// MARK: - Replay infrastructure

private struct ReplayFrame: Codable {
    let timestamp: TimeInterval
    let landmarks: [String: LandmarkPoint]

    struct LandmarkPoint: Codable {
        let x: CGFloat
        let y: CGFloat
        let confidence: Float
    }
}

private struct ReplayRecording: Codable {
    let gesture: String
    let aspectRatio: CGFloat
    let frames: [ReplayFrame]
}

private struct ReplayScore {
    let correctCount: Int
    let wrongCount: Int
    let wrongCommands: [GestureCommand]
    let eventLog: String
}

private func recordingsDirectory() -> URL {
    let source = URL(fileURLWithPath: #filePath)
    let root = source
        .deletingLastPathComponent()
        .deletingLastPathComponent()
    return root.appendingPathComponent("Recordings")
}

private func newestRecording(named gesture: String) -> ReplayRecording? {
    let dir = recordingsDirectory()
    guard let files = try? FileManager.default.contentsOfDirectory(
        at: dir, includingPropertiesForKeys: nil
    ) else { return nil }

    let matches = files
        .filter { $0.lastPathComponent.hasPrefix(gesture + "_") && $0.pathExtension == "json" }
        .sorted { $0.lastPathComponent > $1.lastPathComponent }

    guard let newest = matches.first,
          let data = try? Data(contentsOf: newest) else { return nil }

    return try? JSONDecoder().decode(ReplayRecording.self, from: data)
}

private func replay(_ recording: ReplayRecording) -> ReplayScore {
    let coordinator = GestureCoordinator()
    let expectedCommand = GestureCommand(rawValue: recording.gesture)

    var correctCount = 0
    var wrongCount = 0
    var wrongCommands: [GestureCommand] = []
    var log: [String] = []

    let baseTime = recording.frames.first?.timestamp ?? 0

    for (frameIndex, frame) in recording.frames.enumerated() {
        var landmarks: [JointName: HandLandmark] = [:]
        for (name, point) in frame.landmarks {
            guard let joint = JointName(rawValue: name) else { continue }
            landmarks[joint] = HandLandmark(
                position: CGPoint(x: point.x, y: point.y),
                confidence: point.confidence
            )
        }
        let snapshot = HandSnapshot(
            landmarks: landmarks,
            timestamp: frame.timestamp,
            aspectRatio: recording.aspectRatio
        )
        let output = coordinator.process(snapshot)
        if let event = output.event {
            let relTime = String(format: "%.2f", frame.timestamp - baseTime)
            if event.command == expectedCommand {
                correctCount += 1
                log.append("[\(frameIndex)] t=\(relTime): OK \(event.command.rawValue)")
            } else {
                wrongCount += 1
                wrongCommands.append(event.command)
                log.append("[\(frameIndex)] t=\(relTime): BAD \(event.command.rawValue)")
            }
        }
    }

    return ReplayScore(
        correctCount: correctCount,
        wrongCount: wrongCount,
        wrongCommands: wrongCommands,
        eventLog: log.joined(separator: "\n")
    )
}

// MARK: - Replay tests

struct ReplayTests {
    @Test func replayAlignLeft() throws {
        guard let recording = newestRecording(named: "Align left") else { return }
        let score = replay(recording)
        #expect(score.correctCount >= 10, "Align left: \(score.correctCount) correct")
        #expect(score.wrongCount == 0, "wrong: \(score.wrongCommands)")
    }

    @Test func replayAlignRight() throws {
        guard let recording = newestRecording(named: "Align right") else { return }
        let score = replay(recording)
        #expect(score.correctCount >= 11, "Align right: \(score.correctCount) correct")
        #expect(score.wrongCount == 0, "wrong: \(score.wrongCommands)")
    }

    @Test func replayExpand() throws {
        guard let recording = newestRecording(named: "Expand") else { return }
        let score = replay(recording)
        #expect(score.correctCount >= 5, "Expand: \(score.correctCount) correct")
        #expect(score.wrongCount <= 1, "wrong: \(score.wrongCommands)")
    }

    @Test func replayMoveToMonitor() throws {
        guard let recording = newestRecording(named: "Move to monitor") else { return }
        let score = replay(recording)
        #expect(score.correctCount >= 5, "Move to monitor: \(score.correctCount) correct")
        #expect(score.wrongCount <= 1, "wrong: \(score.wrongCommands)")
    }

    @Test func replayUndo() throws {
        guard let recording = newestRecording(named: "Undo") else { return }
        let score = replay(recording)
        #expect(score.correctCount >= 10, "Undo: \(score.correctCount) correct.\n\(score.eventLog)")
        #expect(score.wrongCount <= 1, "wrong: \(score.wrongCount).\n\(score.eventLog)")
    }
}
