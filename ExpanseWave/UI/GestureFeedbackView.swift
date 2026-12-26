import SwiftUI

struct GestureFeedbackView: View {
    let text: String
    let isComplete: Bool

    var body: some View {
        Text(text)
            .font(.system(size: 24, weight: .semibold, design: .rounded))
            .foregroundStyle(isComplete ? .green : .white)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 12))
            .transition(.opacity.combined(with: .scale))
    }
}
