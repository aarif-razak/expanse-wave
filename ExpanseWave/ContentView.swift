import SwiftUI

struct ContentView: View {
    @State private var viewModel = TrackingViewModel()
    #if DEBUG
    @State private var showDebugPanel = false
    #endif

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
                VStack {
                    HStack {
                        Spacer()
                        Button(showDebugPanel ? "Hide Debug" : "Show Debug") {
                            showDebugPanel.toggle()
                        }
                        .font(.caption2)
                        .padding(4)
                        .background(.black.opacity(0.5))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                        .padding(.trailing, 8)
                        .padding(.top, 4)
                    }
                    if showDebugPanel {
                        DebugPanelView(info: viewModel.debugInfo) { isRecording, gesture in
                            if isRecording {
                                viewModel.startRecording(gesture: gesture)
                            } else {
                                viewModel.stopRecording()
                            }
                        }
                    }
                    Spacer()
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

    }
}
