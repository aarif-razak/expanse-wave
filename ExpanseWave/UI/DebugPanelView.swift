#if DEBUG
import SwiftUI

struct DebugPanelView: View {
    let info: DebugInfo

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("DEBUG").font(.caption2).bold()
            row("Shape", info.handShape)
            row("Openness", info.openness.map { String(format: "%.2f", $0) } ?? "-")
            row("Wrist spd", info.wristSpeed.map { String(format: "%.2f", $0) } ?? "-")
            row("Gesture", info.activeGesture ?? "-")
            if let reason = info.lastResetReason {
                row("Reset", reason)
            }
        }
        .font(.system(size: 11, design: .monospaced))
        .padding(8)
        .background(.black.opacity(0.7))
        .foregroundStyle(.white)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .padding(8)
        .allowsHitTesting(false)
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
