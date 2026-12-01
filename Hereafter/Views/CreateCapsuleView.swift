import CoreLocation
import PhotosUI
import SwiftData
import SwiftUI

struct CreateCapsuleView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: CreateCapsuleViewModel
    @State private var pickerItem: PhotosPickerItem?
    @FocusState private var noteFocused: Bool

    init(location: LocationService, clock: ClockService) {
        _viewModel = State(initialValue: CreateCapsuleViewModel(location: location, clock: clock))
    }

    var body: some View {
        @Bindable var viewModel = viewModel
        NavigationStack {
            Form {
                PhotoSection(viewModel: viewModel, pickerItem: $pickerItem)

                Section {
                    TextField("Dear future me…", text: $viewModel.note, axis: .vertical)
                        .lineLimit(4...10)
                        .focused($noteFocused)
                } header: {
                    Text("A note to future you")
                } footer: {
                    Text("The first line becomes the capsule's name on the map.")
                }

                UnlockConditionSection(viewModel: viewModel)

                LocationPreview(location: viewModel.location)

                if let error = viewModel.errorMessage {
                    Section { Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.red) }
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle("New Capsule")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .keyboard) {
                    Button("Done") { noteFocused = false }
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
            }
            .safeAreaInset(edge: .bottom) {
                // Hidden while typing so it doesn't ride the keyboard and squeeze the form.
                if !noteFocused {
                    VStack(spacing: 6) {
                        if let hint = viewModel.validationMessage {
                            Text(hint).font(.footnote).foregroundStyle(.secondary)
                        }
                        Button {
                            if viewModel.save(in: modelContext) { dismiss() }
                        } label: {
                            Text("Bury it here").font(.headline).frame(maxWidth: .infinity).padding(.vertical, 6)
                        }
                        .buttonStyle(.borderedProminent)
                        .buttonBorderShape(.capsule)
                        .disabled(!viewModel.canSave)
                    }
                    .padding()
                    .background(.bar)
                }
            }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                viewModel.beginPhotoLoad()
                Task {
                    do {
                        guard let data = try await item.loadTransferable(type: Data.self) else {
                            viewModel.photoLoadFailed()
                            return
                        }
                        await viewModel.setPhoto(rawData: data)
                    } catch {
                        viewModel.photoLoadFailed()
                    }
                }
            }
        }
        .interactiveDismissDisabled(viewModel.photoData != nil)
    }
}

private struct PhotoSection: View {
    let viewModel: CreateCapsuleViewModel
    @Binding var pickerItem: PhotosPickerItem?

    var body: some View {
        Section {
            ZStack {
                FilledImage(image: viewModel.previewImage)
                if viewModel.previewImage == nil {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.largeTitle)
                        .foregroundStyle(.secondary)
                }
                if viewModel.isLoadingPhoto {
                    ProgressView().controlSize(.large)
                }
            }
            .frame(height: 240)
            .frame(maxWidth: .infinity)
            .clipped()
            .listRowInsets(EdgeInsets())

            let pickerTitle = viewModel.photoData == nil ? "Choose a photo" : "Choose a different photo"
            PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                Label(pickerTitle, systemImage: "photo.on.rectangle")
            }
            // A second pick while the first is still loading could finish out of order and win.
            .disabled(viewModel.isLoadingPhoto)
        }
    }
}

private struct UnlockConditionSection: View {
    @Bindable var viewModel: CreateCapsuleViewModel

    var body: some View {
        Section {
            Picker("Unlock condition", selection: $viewModel.condition) {
                ForEach(UnlockCondition.allCases) { condition in
                    Text(condition.title).tag(condition)
                }
            }
            .pickerStyle(.segmented)

            switch viewModel.condition {
            case .date:
                DatePicker("Open on", selection: $viewModel.unlockDate,
                           in: viewModel.clock.now..., displayedComponents: [.date, .hourAndMinute])
            case .nextVisit:
                Label("Opens when you come back on a later day.", systemImage: "figure.walk.arrival")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        } header: {
            Text("Unlocks when I'm here and…")
        } footer: {
            Text("You'll always need to be within 50 m of this spot to open it.")
        }
    }
}

private struct LocationPreview: View {
    let location: LocationService

    static func format(_ c: CLLocationCoordinate2D) -> String {
        let style = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(5))
        return "\(c.latitude.formatted(style)), \(c.longitude.formatted(style))"
    }

    var body: some View {
        Section("Buried at") {
            if let here = location.currentLocation {
                Label {
                    Text(Self.format(here.coordinate)).monospacedDigit()
                } icon: {
                    Image(systemName: "mappin.and.ellipse")
                }
                if location.isOverridden {
                    Text("Using debug location override").font(.caption).foregroundStyle(.purple)
                }
            } else {
                Label("Finding your location…", systemImage: "location.slash")
                    .foregroundStyle(.secondary)
            }
        }
    }
}
