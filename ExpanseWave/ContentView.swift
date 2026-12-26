import SwiftUI

struct ContentView: View {
    @State private var viewModel = TrackingViewModel()
    @State private var showDebugPanel = false

    var body: some View {
        ZStack {
            if let error = viewModel.errorMessage {
                VStack(spacing: 12) {
                    Image(systemName: "camera.fill")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                    Text(error)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.secondary)
                }
                .padding()
            } else if viewModel.isRunning {
                CameraPreviewView(
                    session: viewModel.cameraSession,
                    rawLandmarks: viewModel.handLandmarks
                )
                .ignoresSafeArea()

                VStack {
                    HStack {
                        Text(viewModel.handStatus)
                            .font(.caption)
                            .padding(6)
                            .background(.black.opacity(0.5))
                            .foregroundStyle(viewModel.handStatus == "Ready" ? .green : .secondary)
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                            .padding(8)
                        Spacer()
                    }
                    Spacer()
                    if let text = viewModel.feedbackText {
                        GestureFeedbackView(
                            text: text,
                            isComplete: viewModel.feedbackIsComplete
                        )
                        .padding(.bottom, 40)
                        .animation(.easeInOut(duration: 0.2), value: text)
                    }
                }

                #if DEBUG
                if showDebugPanel {
                    DebugPanelView(info: viewModel.debugInfo)
                }
                #endif
            } else {
                ProgressView("Starting camera\u{2026}")
            }
        }
        .frame(minWidth: 480, minHeight: 360)
        .task {
            await viewModel.start()
        }
        #if DEBUG
        .onKeyPress("d") {
            showDebugPanel.toggle()
            return .handled
        }
        #endif
    }
}
