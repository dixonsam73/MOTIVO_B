import SwiftUI

/// One photo or video chosen from Photos, from the moment it is chosen until
/// its data arrives. Photos can take a minute or more to hand over a large
/// video, and until now nothing on the page said so.
///
/// Shared by the two entry editors. It holds no media and changes nothing
/// about what is imported or how it is stored: it only says an import is in
/// flight, lets it be cancelled, and reports one that failed.
@MainActor
final class LibraryAttachmentImport: ObservableObject {
    struct Pending: Identifiable, Equatable {
        let id: UUID
        let kind: AttachmentKind
    }

    /// The import in flight. While it is set, neither another item can be
    /// chosen from Photos nor the entry saved.
    @Published private(set) var pending: Pending?
    /// The tile shown for it: at once for a video, and for a photo only if
    /// it is slow, so an ordinary photo does not flash one.
    @Published private(set) var placeholder: Pending?

    /// How long a photo may take before its tile appears.
    static let photoDelay: Duration = .milliseconds(600)

    private var work: Task<Void, Never>?
    private var reveal: Task<Void, Never>?

    /// Holds the Photos button and Save, from the moment an item is chosen.
    var isPending: Bool { pending != nil }
    /// Whether the tile is up. Later than `isPending` for a photo.
    var showsPending: Bool { placeholder != nil }

    deinit {
        work?.cancel()
        reveal?.cancel()
    }

    /// Fetches the chosen item. `stage` runs with its data, or `failed` with
    /// what to tell the person. Neither runs once it has been cancelled.
    func begin(kind: AttachmentKind, placeholderAfter delay: Duration? = nil,
               load: @escaping @Sendable () async throws -> Data?,
               stage: @escaping @MainActor (Data) -> Void,
               failed: @escaping @MainActor (String) -> Void) {
        cancel()
        let item = Pending(id: UUID(), kind: kind)
        pending = item
        let delay = delay ?? (kind == .video ? .zero : Self.photoDelay)
        if delay == .zero {
            placeholder = item
        } else {
            reveal = Task { [weak self] in
                try? await Task.sleep(for: delay)
                guard let self, self.pending == item else { return }
                self.placeholder = item
            }
        }
        work = Task { [weak self] in
            let data = try? await load()
            // Cancelled, or the editor has gone: what arrived is dropped.
            guard let self, self.pending == item else { return }
            self.clear()
            if let data, !data.isEmpty {
                stage(data)
            } else {
                failed(Self.failureMessage(kind))
            }
        }
    }

    /// Discards the import in flight. Other attachments are not touched, and
    /// the same item can be chosen again.
    func cancel() {
        work?.cancel()
        clear()
    }

    private func clear() {
        reveal?.cancel()
        reveal = nil
        work = nil
        pending = nil
        placeholder = nil
    }

    static func label(_ kind: AttachmentKind) -> String {
        kind == .video ? "Attaching video…" : "Attaching photo…"
    }

    static func failureMessage(_ kind: AttachmentKind) -> String {
        kind == .video ? "This video couldn’t be attached. Please try again."
            : "This photo couldn’t be attached. Please try again."
    }
}

/// The tile that stands in the attachments grid for an import in flight: the
/// size and surface of a thumbnail, a spinner, what is happening, and an × to
/// cancel it.
struct AttachingPlaceholderTile: View {
    let kind: AttachmentKind
    let cancel: () -> Void

    private let tile: CGFloat = 128

    var body: some View {
        ZStack(alignment: .topTrailing) {
            VStack(spacing: 8) {
                ProgressView()
                Text(LibraryAttachmentImport.label(kind))
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 6)
            .frame(width: tile, height: tile)
            .background(Color.secondary.opacity(0.08))
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(Color.secondary.opacity(0.15), lineWidth: 1)
            )
            .accessibilityElement(children: .combine)

            Button(action: cancel) {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.Colors.secondaryText)
                    .padding(8)
                    .background(.ultraThinMaterial, in: Circle())
            }
            .buttonStyle(.plain)
            .padding(6)
            .accessibilityLabel(kind == .video ? "Cancel attaching video" : "Cancel attaching photo")
            .accessibilityIdentifier("button.cancelAttaching")
        }
        .frame(width: tile, alignment: .leading)
    }
}
