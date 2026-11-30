import SwiftUI

/// Cold-to-hot progress bar. `warmth` is clamped to 0...1.
struct WarmthBar: View {
    let warmth: Double

    private var clamped: Double { min(max(warmth, 0), 1) }

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    SwiftUI.Capsule().fill(.quaternary)
                    SwiftUI.Capsule()
                        .fill(LinearGradient(colors: [.blue, .orange, .red], startPoint: .leading, endPoint: .trailing))
                        .mask(alignment: .leading) {
                            SwiftUI.Capsule().frame(width: max(proxy.size.height, proxy.size.width * clamped))
                        }
                        .opacity(clamped > 0 ? 1 : 0)
                }
            }
            .frame(height: 12)
            HStack {
                Text("cold")
                Spacer()
                Text("hot")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
        .animation(.easeInOut(duration: 0.4), value: clamped)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Warmth")
        .accessibilityValue(Text(clamped, format: .percent.precision(.fractionLength(0))))
    }
}

#Preview {
    VStack(spacing: 24) {
        WarmthBar(warmth: 0)
        WarmthBar(warmth: 0.35)
        WarmthBar(warmth: 1)
    }
    .padding()
}
