import CoreLocation
import SwiftData
import SwiftUI

struct SettingsView: View {
    @State private var viewModel: SettingsViewModel

    init(location: LocationService, clock: ClockService) {
        _viewModel = State(initialValue: SettingsViewModel(location: location, clock: clock))
    }

    var body: some View {
        Form {
            PrivacySection(location: viewModel.location)
            #if DEBUG
            DebugSection(viewModel: viewModel)
            #endif
        }
        .navigationTitle("Settings")
    }
}

private struct PrivacySection: View {
    let location: LocationService

    private var statusText: String {
        switch location.authorizationStatus {
        case .authorizedAlways, .authorizedWhenInUse: "While using"
        case .denied: "Denied"
        case .restricted: "Restricted"
        case .notDetermined: "Not asked yet"
        @unknown default: "Unknown"
        }
    }

    var body: some View {
        Section("Privacy") {
            LabeledContent("Location", value: statusText)
            if let url = URL(string: UIApplication.openSettingsURLString) {
                Link("Open iOS Settings", destination: url)
            }
        }
    }
}

#if DEBUG
/// Debug builds only: fake location and date so unlocks can be tested in the simulator or a demo.
private struct DebugSection: View {
    @Bindable var viewModel: SettingsViewModel
    @Query(sort: \Capsule.createdAt, order: .reverse) private var capsules: [Capsule]
    @FocusState private var editingCoordinate: Bool

    var body: some View {
        Section {
            Toggle("Override location", isOn: $viewModel.isLocationOverridden)
            if viewModel.isLocationOverridden {
                LabeledContent("Latitude") {
                    TextField("39.952200", text: $viewModel.latitudeText)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.numbersAndPunctuation)
                        .focused($editingCoordinate)
                        .onSubmit(viewModel.applyCoordinateText)
                }
                LabeledContent("Longitude") {
                    TextField("-75.193200", text: $viewModel.longitudeText)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.numbersAndPunctuation)
                        .focused($editingCoordinate)
                        .onSubmit(viewModel.applyCoordinateText)
                }
                if let error = viewModel.coordinateError {
                    Text(error).font(.footnote).foregroundStyle(.red)
                }
                Button("Apply coordinates") {
                    editingCoordinate = false
                    viewModel.applyCoordinateText()
                }
                if !capsules.isEmpty {
                    Menu {
                        ForEach(capsules) { capsule in
                            Button(capsule.title) { viewModel.move(to: capsule.coordinate) }
                        }
                    } label: {
                        // Full-width hit area: a bare Menu in a Form row only responds on its text.
                        Text("Jump to a capsule")
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                }
            }

            Toggle("Override date", isOn: $viewModel.isDateOverridden)
            if viewModel.isDateOverridden {
                DatePicker("Now is", selection: $viewModel.overrideDate)
            }
        } header: {
            Text("Developer (debug builds)")
        } footer: {
            Text("Overrides apply everywhere in the app and reset when it relaunches.")
        }
    }
}
#endif
