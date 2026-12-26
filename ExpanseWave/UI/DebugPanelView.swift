#if DEBUG
import SwiftUI

struct DebugPanelView: View {
    let info: DebugInfo
    @State private var isRecording = false
    @State private var selectedGesture: String = GestureCommand.expand.rawValue
    var onRecordToggle: ((Bool, String) -> Void)?

    private static let gestureOptions: [String] = {
        GestureCommand.allCases.map(\.rawValue) + ["Normal"]
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("DEBUG").font(.caption2).bold()
            row("Shape", info.handShape)
            row("Openness", info.openness.map { String(format: "%.2f", $0) } ?? "-")
            row("Wrist spd", info.wristSpeed.map { String(format: "%.2f", $0) } ?? "-")
            row("Gesture", info.activeGesture ?? "-")
            row("Count", info.gestureCount.map { String($0) } ?? "-")
            row("Conf", info.confidence.map { String(format: "%.0f%%", $0 * 100) } ?? "-")
            if let reason = info.lastResetReason {
                row("Reset", reason)
            }

            Divider().background(.gray)

            HStack(spacing: 4) {
                Picker("", selection: $selectedGesture) {
                    ForEach(Self.gestureOptions, id: \.self) { name in
                        Text(name).tag(name)
                    }
                }
                .labelsHidden()
                .frame(width: 80)

                Button(isRecording ? "Stop" : "Record") {
                    isRecording.toggle()
                    onRecordToggle?(isRecording, selectedGesture)
                }
                .font(.caption2)
            }

            if let result = info.lastSaveResult {
                Text(result)
                    .font(.system(size: 9))
                    .foregroundStyle(result.hasPrefix("Saved") ? .green : .red)
                    .lineLimit(2)
            }
        }
        .font(.system(size: 11, design: .monospaced))
        .padding(8)
        .background(.black.opacity(0.7))
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(8)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(spacing: 4) {
            Text(label + ":")
                .foregroundStyle(.gray)
            Text(value)
        }
    }
}
#endif
