import MapKit
import SwiftData
import SwiftUI

struct CapsuleMapView: View {
    @Query(sort: \Capsule.createdAt, order: .reverse) private var capsules: [Capsule]
    @Environment(ClockService.self) private var clock
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: CapsuleMapViewModel

    init(location: LocationService) {
        _viewModel = State(initialValue: CapsuleMapViewModel(location: location))
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            CapsuleMap(capsules: capsules, viewModel: viewModel)
                .safeAreaInset(edge: .bottom) { MapOverlay(isEmpty: capsules.isEmpty, viewModel: viewModel) }
                .navigationTitle("Hereafter")
                .navigationBarTitleDisplayMode(.inline)
                .toolbarBackground(.visible, for: .navigationBar)
                .navigationDestination(item: $viewModel.selectedCapsule) { capsule in
                    CapsuleDestinationView(capsule: capsule, location: viewModel.location, clock: clock) {
                        viewModel.delete(capsule, in: modelContext)
                    }
                }
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink {
                            SettingsView(location: viewModel.location, clock: clock)
                        } label: {
                            Image(systemName: "gearshape")
                        }
                        .accessibilityLabel("Settings")
                    }
                }
                .sheet(isPresented: $viewModel.isShowingCreate) {
                    CreateCapsuleView(location: viewModel.location, clock: clock)
                }
                .onChange(of: viewModel.location.overrideKey) { viewModel.recenter() }
                .alert(
                    "Couldn't delete",
                    isPresented: Binding(
                        get: { viewModel.errorMessage != nil },
                        set: { if !$0 { viewModel.errorMessage = nil } })
                ) {
                    Button("OK", role: .cancel) {}
                } message: {
                    Text(viewModel.errorMessage ?? "")
                }
        }
    }
}

/// Locked capsules show the detail screen; once opened, the same destination swaps to Then vs. Now.
/// Both get the same delete button, so sealed capsules can be deleted too.
private struct CapsuleDestinationView: View {
    let capsule: Capsule
    let location: LocationService
    let clock: ClockService
    let onDelete: () -> Void
    @State private var isConfirmingDelete = false

    var body: some View {
        Group {
            if capsule.isOpened {
                ThenVsNowView(capsule: capsule)
            } else {
                LockedCapsuleView(capsule: capsule, location: location, clock: clock)
            }
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(role: .destructive) { isConfirmingDelete = true } label: {
                    Image(systemName: "trash")
                }
                .accessibilityLabel("Delete capsule")
            }
        }
        .confirmationDialog(
            "Delete \u{201C}\(capsule.title)\u{201D}?", isPresented: $isConfirmingDelete, titleVisibility: .visible
        ) {
            Button("Delete", role: .destructive, action: onDelete)
        } message: {
            Text(capsule.isOpened
                ? "Its photos and note will be gone for good."
                : "It hasn't been opened yet. Its photo and note will be gone for good, unseen.")
        }
    }
}

private struct CapsuleMap: View {
    let capsules: [Capsule]
    @Bindable var viewModel: CapsuleMapViewModel

    var body: some View {
        Map(position: $viewModel.position) {
            UserAnnotation()
            if let fake = viewModel.location.overrideCoordinate {
                // Debug position as overlays, not an Annotation: overlays draw under pins and never take
                // taps, so "Jump to a capsule" (which lands exactly on a pin) can't block opening it.
                MapCircle(center: fake, radius: Proximity.unlockRadius)
                    .foregroundStyle(.purple.opacity(0.12))
                    .stroke(.purple.opacity(0.6), lineWidth: 1)
                MapCircle(center: fake, radius: 6)
                    .foregroundStyle(.purple)
                    .stroke(.white, lineWidth: 2)
            }
            ForEach(capsules) { capsule in
                Annotation(capsule.title, coordinate: capsule.coordinate) {
                    Button { viewModel.selectedCapsule = capsule } label: {
                        ObservedPin(capsule: capsule)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .mapControls {
            MapUserLocationButton()
            MapCompass()
        }
    }
}

/// Reads `isOpened` inside its own `body` so Observation tracks it; reads made directly in the
/// `Map` content builder are not tracked, which left opened capsules showing a padlock.
private struct ObservedPin: View {
    let capsule: Capsule

    var body: some View {
        CapsulePinView(isOpened: capsule.isOpened)
    }
}

private struct MapOverlay: View {
    let isEmpty: Bool
    let viewModel: CapsuleMapViewModel

    var body: some View {
        VStack(spacing: 10) {
            if let hint = viewModel.buryHint {
                HintLabel(text: hint, showsSettingsLink: viewModel.location.isDenied)
            } else if isEmpty {
                HintLabel(text: "Bury a photo here. It opens when you come back.", showsSettingsLink: false)
            }
            Button(action: viewModel.buryTapped) {
                Label("Bury here", systemImage: "plus")
                    .font(.headline)
                    .padding(.horizontal, 28)
                    .padding(.vertical, 14)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .disabled(!viewModel.canBury)
            .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
        }
        .padding(.bottom, 8)
    }
}

private struct HintLabel: View {
    let text: String
    let showsSettingsLink: Bool

    var body: some View {
        HStack(spacing: 8) {
            Text(text)
            if showsSettingsLink, let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Settings", destination: url).bold()
            }
        }
        .font(.footnote)
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(.regularMaterial, in: SwiftUI.Capsule())
    }
}

extension LocationService {
    /// Equatable stand-in for the non-Equatable override coordinate, for `onChange`.
    var overrideKey: [Double]? {
        overrideCoordinate.map { [$0.latitude, $0.longitude] }
    }
}
