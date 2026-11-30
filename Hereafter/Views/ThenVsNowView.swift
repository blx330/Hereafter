import PhotosUI
import SwiftData
import SwiftUI

struct ThenVsNowView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: ThenVsNowViewModel
    @State private var pickerItem: PhotosPickerItem?

    init(capsule: Capsule) {
        _viewModel = State(initialValue: ThenVsNowViewModel(capsule: capsule))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                Text(viewModel.dateRangeText)
                    .font(.headline)
                    .foregroundStyle(.secondary)

                if viewModel.nowImage != nil {
                    CompareSlider(viewModel: viewModel)
                } else {
                    ThenOnlyCard(image: viewModel.thenImage, isLoading: viewModel.isLoadingPhoto)
                }

                let pickerTitle = viewModel.nowImage == nil ? "Add a photo from today" : "Replace today's photo"
                PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                    Label(pickerTitle, systemImage: "photo.badge.plus")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .disabled(viewModel.isLoadingPhoto)

                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle").foregroundStyle(.red)
                }

                OriginalNoteCard(capsule: viewModel.capsule)
            }
            .padding()
        }
        .navigationTitle(viewModel.capsule.title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            viewModel.beginPhotoLoad()
            Task {
                do {
                    guard let data = try await item.loadTransferable(type: Data.self) else {
                        viewModel.photoLoadFailed()
                        return
                    }
                    await viewModel.setNewPhoto(rawData: data, in: modelContext)
                } catch {
                    viewModel.photoLoadFailed()
                }
            }
        }
    }
}

/// Wipe comparison: NOW underneath, THEN on top masked to `split` of the width.
private struct CompareSlider: View {
    let viewModel: ThenVsNowViewModel

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let x = width * viewModel.split
            ZStack(alignment: .leading) {
                FilledImage(image: viewModel.nowImage)
                FilledImage(image: viewModel.thenImage)
                    .mask(alignment: .leading) { Rectangle().frame(width: x) }
                DividerHandle()
                    .position(x: x, y: proxy.size.height / 2)
                CornerLabels()
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { viewModel.drag(toX: $0.location.x, width: width) }
            )
        }
        .frame(height: 420)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Then and now comparison")
        .accessibilityValue("\(Int(viewModel.split * 100)) percent then")
        .accessibilityAdjustableAction { direction in
            let step = direction == .increment ? 0.1 : -0.1
            viewModel.split = min(max(viewModel.split + step, 0), 1)
        }
    }
}

private struct DividerHandle: View {
    var body: some View {
        ZStack {
            Rectangle().fill(.white).frame(width: 3).shadow(radius: 2)
            Image(systemName: "chevron.left.chevron.right")
                .font(.footnote.bold())
                .foregroundStyle(.primary)
                .frame(width: 40, height: 40)
                .background(.regularMaterial, in: Circle())
                .shadow(radius: 3)
        }
    }
}

private struct CornerLabels: View {
    var body: some View {
        VStack {
            HStack {
                Tag(text: "THEN")
                Spacer()
                Tag(text: "NOW")
            }
            Spacer()
        }
        .padding(12)
        .allowsHitTesting(false)
    }

    private struct Tag: View {
        let text: String
        var body: some View {
            Text(text)
                .font(.caption.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(.ultraThinMaterial, in: SwiftUI.Capsule())
        }
    }
}

private struct ThenOnlyCard: View {
    let image: UIImage?
    let isLoading: Bool

    var body: some View {
        ZStack {
            FilledImage(image: image)
            if isLoading { ProgressView().controlSize(.large) }
        }
        .frame(height: 420)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

private struct OriginalNoteCard: View {
    let capsule: Capsule

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(capsule.note.isEmpty ? "No note" : "“\(capsule.note)”")
                .font(.body)
                .italic(!capsule.note.isEmpty)
            Text("— you, \(capsule.createdAt.formatted(.dateTime.month(.wide).year()))")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
