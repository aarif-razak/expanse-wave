import AVFoundation
import SwiftUI

struct CameraPreviewView: NSViewRepresentable {
    let session: AVCaptureSession
    var rawLandmarks: [JointName: CGPoint] = [:]

    func makeNSView(context: Context) -> PreviewNSView {
        let view = PreviewNSView()
        view.previewLayer.session = session
        view.previewLayer.videoGravity = .resizeAspectFill
        // Mirror only the preview layer — Vision gets unmirrored frames
        if let connection = view.previewLayer.connection {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = true
        }
        return view
    }

    func updateNSView(_ nsView: PreviewNSView, context: Context) {
        // The preview layer connection may not exist at makeNSView time
        // (session not yet running), so apply mirroring here too
        if let connection = nsView.previewLayer.connection {
            connection.automaticallyAdjustsVideoMirroring = false
            connection.isVideoMirrored = true
        }
        nsView.updateLandmarks(rawLandmarks)
    }
}

class PreviewNSView: NSView {
    let previewLayer = AVCaptureVideoPreviewLayer()
    private let landmarkLayer = CALayer()
    private var dotLayers: [CAShapeLayer] = []
    private var boneLayers: [CAShapeLayer] = []

    private static let bones: [(JointName, JointName)] = [
        (.wrist, .thumbCMC), (.thumbCMC, .thumbMP), (.thumbMP, .thumbIP), (.thumbIP, .thumbTip),
        (.wrist, .indexMCP), (.indexMCP, .indexPIP), (.indexPIP, .indexDIP), (.indexDIP, .indexTip),
        (.wrist, .middleMCP), (.middleMCP, .middlePIP), (.middlePIP, .middleDIP), (.middleDIP, .middleTip),
        (.wrist, .ringMCP), (.ringMCP, .ringPIP), (.ringPIP, .ringDIP), (.ringDIP, .ringTip),
        (.wrist, .littleMCP), (.littleMCP, .littlePIP), (.littlePIP, .littleDIP), (.littleDIP, .littleTip),
    ]

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer = previewLayer
        landmarkLayer.frame = previewLayer.bounds
        previewLayer.addSublayer(landmarkLayer)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError()
    }

    override func layout() {
        super.layout()
        previewLayer.frame = bounds
        landmarkLayer.frame = bounds
    }

    func updateLandmarks(_ rawLandmarks: [JointName: CGPoint]) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)

        // Clear old drawing
        for layer in dotLayers { layer.removeFromSuperlayer() }
        for layer in boneLayers { layer.removeFromSuperlayer() }
        dotLayers.removeAll()
        boneLayers.removeAll()

        guard !rawLandmarks.isEmpty else {
            CATransaction.commit()
            return
        }

        // Convert each Vision point to a capture-device point (flip y only),
        // then use the preview layer to map to view coordinates
        var converted: [JointName: CGPoint] = [:]
        for (joint, raw) in rawLandmarks {
            let capturePoint = CGPoint(x: raw.x, y: 1 - raw.y)
            let viewPoint = previewLayer.layerPointConverted(fromCaptureDevicePoint: capturePoint)
            converted[joint] = viewPoint
        }

        // Draw bones
        for (from, to) in Self.bones {
            guard let p1 = converted[from], let p2 = converted[to] else { continue }
            let path = CGMutablePath()
            path.move(to: p1)
            path.addLine(to: p2)
            let boneLayer = CAShapeLayer()
            boneLayer.path = path
            boneLayer.strokeColor = NSColor.green.withAlphaComponent(0.6).cgColor
            boneLayer.lineWidth = 2
            boneLayer.fillColor = nil
            landmarkLayer.addSublayer(boneLayer)
            boneLayers.append(boneLayer)
        }

        // Draw joint dots
        for (joint, point) in converted {
            let dotLayer = CAShapeLayer()
            if joint == .wrist {
                let rect = CGRect(x: point.x - 8, y: point.y - 8, width: 16, height: 16)
                dotLayer.path = CGPath(ellipseIn: rect, transform: nil)
                dotLayer.fillColor = NSColor.cyan.cgColor
            } else {
                let rect = CGRect(x: point.x - 4, y: point.y - 4, width: 8, height: 8)
                dotLayer.path = CGPath(ellipseIn: rect, transform: nil)
                dotLayer.fillColor = NSColor.green.cgColor
            }
            landmarkLayer.addSublayer(dotLayer)
            dotLayers.append(dotLayer)
        }

        CATransaction.commit()
    }
}
