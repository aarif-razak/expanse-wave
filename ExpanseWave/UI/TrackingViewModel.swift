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

    // Debug info (populated each frame)
    var debugInfo: DebugInfo = DebugInfo()

    private let cameraManager = CameraManager()
    private nonisolated(unsafe) let handTracker = HandTracker()
    private nonisolated(unsafe) let coordinator = GestureCoordinator()
    private var feedbackTimer: Timer?

    private var confidenceSum: Float = 0
    private var confidenceCount: Int = 0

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
            Task { @MainActor [weak self] in
                guard let self else { return }
                handLandmarks = [:]
                handStatus = "No hand"
                debugInfo.handShape = "None"
                debugInfo.openness = nil
                debugInfo.wristSpeed = nil
                if feedbackText != nil && feedbackIsComplete {
                    // Let completed feedback linger
                } else if feedbackText != nil && !feedbackIsComplete {
                    feedbackText = nil
                    confidenceSum = 0
                    confidenceCount = 0
                }
            }
            return
        }

        let snapshot = result.snapshot
        let output = coordinator.process(snapshot)

        // Compute confidence from the snapshot's landmarks
        var frameConf: Float = 0
        var frameCount: Float = 0
        for (_, lm) in snapshot.landmarks {
            frameConf += lm.confidence
            frameCount += 1
        }
        let avgFrameConf = frameCount > 0 ? frameConf / frameCount : 0

        let hasWrist = snapshot.position(of: .wrist) != nil
        let status = hasWrist ? "Ready" : "Wrist not visible"

        // Build debug info
        let openness = HandAnalysis.handOpenness(snapshot)
        let handShape: String
        if HandAnalysis.isPointingHand(snapshot) {
            handShape = "Pointing"
        } else if HandAnalysis.isRelaxedOpenHand(snapshot) {
            handShape = "Open"
        } else {
            let state = HandAnalysis.handState(snapshot)
            switch state {
            case .open: handShape = "Open"
            case .closed: handShape = "Closed"
            case .indeterminate: handShape = "Indeterminate"
            }
        }

        let debugOut = coordinator.debugOutput

        Task { @MainActor [weak self] in
            guard let self else { return }
            handLandmarks = result.rawPositions
            handStatus = status

            debugInfo.handShape = handShape
            debugInfo.openness = openness
            debugInfo.activeGesture = debugOut.activeGesture
            debugInfo.gestureCount = debugOut.gestureCount
            debugInfo.lastResetReason = debugOut.lastResetReason
            debugInfo.wristSpeed = debugOut.wristSpeed

            if let event = output.event {
                confidenceSum += avgFrameConf
                confidenceCount += 1
                let gestureConf = confidenceCount > 0 ? confidenceSum / Float(confidenceCount) : avgFrameConf
                showCommand(event.command.rawValue, confidence: gestureConf)
                confidenceSum = 0
                confidenceCount = 0
            } else if output.progress != nil {
                confidenceSum += avgFrameConf
                confidenceCount += 1
                feedbackText = output.progress?.label
                feedbackIsComplete = false
            } else {
                if !feedbackIsComplete {
                    confidenceSum = 0
                    confidenceCount = 0
                }
            }
        }
    }

    private func showCommand(_ name: String, confidence: Float) {
        let pct = Int((confidence * 100).rounded())
        feedbackText = "\(name) (\(pct)%)"
        feedbackIsComplete = true
        feedbackTimer?.invalidate()
        feedbackTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { [weak self] _ in
            self?.feedbackText = nil
            self?.feedbackIsComplete = false
        }
    }
}
