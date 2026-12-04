import AppKit

/// Puts secrets on the clipboard for this Mac only, marked concealed and transient,
/// and clears them after a delay if the clipboard still holds what was put there.
@MainActor
final class Clipboard {
    private static let concealed = NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType")
    private static let transient = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

    private var clearTask: Task<Void, Never>?

    func copy(_ value: String, clearAfter seconds: Int) {
        let pasteboard = NSPasteboard.general
        pasteboard.prepareForNewContents(with: .currentHostOnly)
        pasteboard.setString(value, forType: .string)
        pasteboard.setData(Data(), forType: Self.concealed)
        pasteboard.setData(Data(), forType: Self.transient)
        let ownChangeCount = pasteboard.changeCount

        clearTask?.cancel()
        clearTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled, pasteboard.changeCount == ownChangeCount else { return }
            pasteboard.clearContents()
        }
    }
}
