import SwiftData
import SwiftUI

struct LockedCapsuleView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: CapsuleDetailViewModel

    init(capsule: Capsule, location: LocationService, clock: ClockService) {
        _viewModel = State(initialValue: CapsuleDetailViewModel(capsule: capsule, location: location, clock: clock))
    }

    var body: some View {
        // Re-evaluates time-based conditions periodically; location and debug overrides update via observation.
        TimelineView(.periodic(from: .now, by: 15)) { _ in
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    BlurredPreview(photo: viewModel.photo, blurRadius: viewModel.blurRadius)
                    CapsuleHeader(capsule: viewModel.capsule)
                    ProximitySection(distanceText: viewModel.distanceText, warmth: viewModel.warmth)
                    UnlockChecklist(items: viewModel.checklist)
                    if let error = viewModel.errorMessage {
                        Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.red)
                    }
                    OpenButton(isEnabled: viewModel.canOpen) {
                        withAnimation { _ = viewModel.open(in: modelContext) }
                    }
                }
                .padding()
            }
        }
        .navigationTitle("Locked Capsule")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.success, trigger: viewModel.canOpen) { old, new in !old && new }
    }
}

private struct BlurredPreview: View {
    let photo: UIImage?
    let blurRadius: Double

    var body: some View {
        ZStack {
            FilledImage(image: photo)
                .blur(radius: blurRadius, opaque: true)
                .animation(.easeInOut(duration: 0.6), value: blurRadius)

            Image(systemName: "lock.fill")
                .font(.title)
                .foregroundStyle(.white)
                .padding(20)
                .background(.ultraThinMaterial, in: Circle())
        }
        .frame(height: 300)
        .frame(maxWidth: .infinity)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Blurred photo, sharpens as you get closer")
    }
}

private struct CapsuleHeader: View {
    let capsule: Capsule

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(capsule.title).font(.title2.bold()).lineLimit(2)
            Text("Buried \(capsule.createdAt.formatted(date: .long, time: .omitted))")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct ProximitySection: View {
    let distanceText: String
    let warmth: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(distanceText)
                .font(.title.weight(.semibold))
                .monospacedDigit()
                .contentTransition(.numericText())
            WarmthBar(warmth: warmth)
        }
    }
}

private struct UnlockChecklist: View {
    let items: [ChecklistItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("To unlock").font(.headline)
            ForEach(items) { ConditionRow(item: $0) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

private struct ConditionRow: View {
    let item: ChecklistItem

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: item.isMet ? "checkmark.circle.fill" : "circle")
                .foregroundStyle(item.isMet ? Color.green : Color.secondary)
                .contentTransition(.symbolEffect(.replace))
            Text(item.title)
                .foregroundStyle(item.isMet ? .primary : .secondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(item.isMet ? "Done" : "Not yet")
    }
}

private struct OpenButton: View {
    let isEnabled: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("Open capsule", systemImage: isEnabled ? "lock.open.fill" : "lock.fill")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .disabled(!isEnabled)
    }
}
