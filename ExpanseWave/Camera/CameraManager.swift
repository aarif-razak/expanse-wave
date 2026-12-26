import AVFoundation
import CoreImage

enum CameraError: Error, CustomStringConvertible {
    case notAuthorized
    case noCamera
    case setupFailed(String)

    var description: String {
        switch self {
        case .notAuthorized: "Camera access denied"
        case .noCamera: "No camera found"
        case .setupFailed(let reason): "Camera setup failed: \(reason)"
        }
    }
}

final class CameraManager: NSObject, @unchecked Sendable {
    let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let processingQueue = DispatchQueue(label: "com.expansewave.camera", qos: .userInteractive)
    private var frameHandler: ((CMSampleBuffer) -> Void)?

    var aspectRatio: CGFloat {
        guard let input = session.inputs.first as? AVCaptureDeviceInput else { return 16.0 / 9.0 }
        let dims = CMVideoFormatDescriptionGetDimensions(input.device.activeFormat.formatDescription)
        return CGFloat(dims.width) / CGFloat(dims.height)
    }

    func requestAccess() async -> Bool {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        switch status {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }

    func setUp(onFrame: @escaping (CMSampleBuffer) -> Void) throws {
        frameHandler = onFrame

        guard let camera = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .unspecified) else {
            throw CameraError.noCamera
        }

        session.beginConfiguration()
        session.sessionPreset = .high

        let input = try AVCaptureDeviceInput(device: camera)
        guard session.canAddInput(input) else {
            session.commitConfiguration()
            throw CameraError.setupFailed("Cannot add camera input")
        }
        session.addInput(input)

        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.setSampleBufferDelegate(self, queue: processingQueue)
        guard session.canAddOutput(videoOutput) else {
            session.commitConfiguration()
            throw CameraError.setupFailed("Cannot add video output")
        }
        session.addOutput(videoOutput)

        session.commitConfiguration()
    }

    func start() {
        processingQueue.async { [weak self] in
            self?.session.startRunning()
        }
    }

    func stop() {
        processingQueue.async { [weak self] in
            self?.session.stopRunning()
        }
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    nonisolated func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        frameHandler?(sampleBuffer)
    }
}
