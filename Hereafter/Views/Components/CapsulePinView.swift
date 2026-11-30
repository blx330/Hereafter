import SwiftUI

/// Map pin: padlock for a sealed capsule, check mark for an opened one.
struct CapsulePinView: View {
    let isOpened: Bool

    var body: some View {
        Image(systemName: isOpened ? "checkmark" : "lock.fill")
            .font(.system(size: 14, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 34, height: 34)
            .background(isOpened ? Color.green : Color.accentColor, in: Circle())
            .overlay(Circle().stroke(.white, lineWidth: 2))
            .shadow(color: .black.opacity(0.25), radius: 3, y: 2)
            .accessibilityLabel(isOpened ? "Opened capsule" : "Locked capsule")
    }
}

#Preview {
    HStack { CapsulePinView(isOpened: false); CapsulePinView(isOpened: true) }
}
