import AVFoundation
import Observation

@Observable
final class TrackingViewModel {
    var feedbackText: String?
    var feedbackIsComplete = false
    var errorMessage: String?
    var isRunning = false
    var handLandmarks: [JointName: CGPoint] = [:]
    var handStatus: String = "No hand"
    var debugInfo: DebugInfo = DebugInfo()

    private let cameraManager = CameraManager()
    private nonisolated(unsafe) let handTracker = HandTracker()
    private nonisolated(unsafe) let coordinator = GestureCoordinator()
    private var feedbackTimer: Timer?

    #if DEBUG
    private nonisolated(unsafe) let recorder = GestureRecorder()
    var isRecording: Bool { recorder.isRecording }
    #endif

    var cameraSession: AVCaptureSession { cameraManager.session }

    func start() async {
        guard await cameraManager.requestAccess() else {
            errorMessage = "Camera access denied. Open System Settings > Privacy & Security > Camera to allow access."
            return
        }

        do {
            try cameraManager.setUp { [weak self] sampleBuffer in
                self?.handleFrame(sampleBuffer)
            }
        } catch {
            errorMessage = (error as? CameraError)?.description ?? error.localizedDescription
            return
        }

        cameraManager.start()
        isRunning = true
    }

    func stop() {
        cameraManager.stop()
        isRunning = false
    }

    private nonisolated func handleFrame(_ sampleBuffer: CMSampleBuffer) {
        let aspectRatio = cameraManager.aspectRatio

        guard let result = handTracker.process(sampleBuffer, aspectRatio: aspectRatio) else {
            handleNoHand(aspectRatio: aspectRatio)
            return
        }

        let snapshot = result.snapshot
        #if DEBUG
        recorder.record(snapshot)
        #endif
        let output = coordinator.process(snapshot)
        let avgFrameConf = averageConfidence(snapshot)
        let status = snapshot.position(of: .wrist) != nil ? "Ready" : "Wrist not visible"
        let handShape = classifyHandShape(snapshot)
        var info = coordinator.debugOutput
        info.handShape = handShape
        info.openness = HandAnalysis.handOpenness(snapshot)

        Task { @MainActor [weak self] in
            guard let self else { return }
            handLandmarks = result.rawPositions
            handStatus = status
            debugInfo = info
            updateFeedback(output: output, confidence: avgFrameConf)
        }
    }

    private nonisolated func handleNoHand(aspectRatio: CGFloat) {
        let noHandSnapshot = HandSnapshot(
            landmarks: [:],
            timestamp: ProcessInfo.processInfo.systemUptime,
            aspectRatio: aspectRatio
        )
        #if DEBUG
        recorder.record(noHandSnapshot)
        #endif
        let _ = coordinator.process(noHandSnapshot)

        Task { @MainActor [weak self] in
            guard let self else { return }
            handLandmarks = [:]
            handStatus = "No hand"
            debugInfo.handShape = "None"
            debugInfo.openness = nil
            debugInfo.wristSpeed = nil
            if feedbackText != nil && !feedbackIsComplete {
                feedbackText = nil
            }
        }
    }

    private nonisolated func averageConfidence(_ snapshot: HandSnapshot) -> Float {
        var total: Float = 0
        var count: Float = 0
        for (_, lm) in snapshot.landmarks {
            total += lm.confidence
            count += 1
        }
        return count > 0 ? total / count : 0
    }

    private nonisolated func classifyHandShape(_ snapshot: HandSnapshot) -> String {
        if HandAnalysis.isPointingHand(snapshot) { return "Pointing" }
        if HandAnalysis.isRelaxedOpenHand(snapshot) { return "Open" }
        switch HandAnalysis.handState(snapshot) {
        case .open: return "Open"
        case .closed: return "Closed"
        case .unknown: return "Indeterminate"
        }
    }

    private func updateFeedback(output: GestureCoordinator.Output, confidence: Float) {
        debugInfo.confidence = confidence
        if let event = output.event {
            showCommand(event.command.rawValue)
        } else if let progress = output.progress {
            feedbackText = progress.label
            feedbackIsComplete = false
        } else if !feedbackIsComplete {
            feedbackText = nil
        }
    }

    private func showCommand(_ name: String) {
        feedbackText = name
        feedbackIsComplete = true
        feedbackTimer?.invalidate()
        feedbackTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { [weak self] _ in
            self?.feedbackText = nil
            self?.feedbackIsComplete = false
        }
    }

    #if DEBUG
    func startRecording(gesture: String) {
        recorder.start(gesture: gesture, aspectRatio: cameraManager.aspectRatio)
    }

    func stopRecording() {
        let result = recorder.stop()
        debugInfo.lastSaveResult = result.path ?? result.error
    }
    #endif
}
