import SwiftUI
import UniformTypeIdentifiers

/// Handles exporting files to the share sheet or Files app.
public enum FileExportService {

    /// Save data as a temporary file and present the share sheet. The file sits in its own folder, removed when the
    /// sheet closes.
    public static func share(
        data: Data,
        filename: String,
        from view: UIView? = nil
    ) {
        if CanonHost.captureExport(data, filename, view) { return }
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        let url = folder.appendingPathComponent(safeFilename(filename))
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try data.write(to: url)
        } catch {
            try? FileManager.default.removeItem(at: folder)
            return
        }
        share(files: [url], from: view) { try? FileManager.default.removeItem(at: folder) }
    }

    /// Hand files to the share sheet, or to the Files picker when the host saves; `onEnd` runs when it closes.
    public static func share(files: [URL], from view: UIView? = nil, onEnd: (() -> Void)? = nil) {
        if CanonHost.savesToFiles() {
            let picker = SavePicker(forExporting: files, asCopy: true)
            picker.onEnd = onEnd
            present(picker, from: view)
            return
        }
        let sheet = UIActivityViewController(activityItems: files, applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, _, _, _ in onEnd?() }
        present(sheet, from: view)
    }

    private final class SavePicker: UIDocumentPickerViewController {
        var onEnd: (() -> Void)?

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            guard isBeingDismissed else { return }
            onEnd?()
            onEnd = nil
        }
    }

    /// `name` with path separators and control characters replaced, so it stays one file name.
    public nonisolated static func safeFilename(_ name: String) -> String {
        let banned = CharacterSet(charactersIn: "/\\:").union(.controlCharacters).union(.newlines)
        let cleaned = String(String.UnicodeScalarView(name.unicodeScalars.map { banned.contains($0) ? "-" : $0 }))
        return cleaned.trimmingCharacters(in: .whitespaces).isEmpty ? "export" : cleaned
    }

    /// Share a UIImage directly.
    public static func share(image: UIImage, from view: UIView? = nil) {
        if CanonHost.capturesFiles(), let png = image.pngData(), CanonHost.captureExport(png, "image.png", view) { return }
        present(UIActivityViewController(activityItems: [image], applicationActivities: nil), from: view)
    }

    /// Share a string.
    public static func share(text: String, from view: UIView? = nil) {
        present(UIActivityViewController(activityItems: [text], applicationActivities: nil), from: view)
    }

    /// Clean up old temp files.
    public static func cleanTemp() {
        let tempDir = FileManager.default.temporaryDirectory
        let contents = (try? FileManager.default.contentsOfDirectory(
            at: tempDir, includingPropertiesForKeys: nil
        )) ?? []
        for url in contents {
            try? FileManager.default.removeItem(at: url)
        }
    }

    #if DEBUG
    public static func selfCheck() {
        assert(safeFilename("Warm / Cozy.ase") == "Warm - Cozy.ase")
        assert(safeFilename("a:b\\c\nd.png") == "a-b-c-d.png")
        assert(safeFilename("/") == "-")
        assert(safeFilename("") == "export")
    }
    #endif

    // MARK: - Private

    private static func present(_ sheet: UIViewController, from view: UIView?) {
        guard let scene = view?.window?.windowScene ?? UIApplication.shared.connectedScenes.first as? UIWindowScene,
              var top = scene.windows.first?.rootViewController else { return }
        while let next = top.presentedViewController, !next.isBeingDismissed { top = next }
        if sheet is UIActivityViewController, let popover = sheet.popoverPresentationController {
            popover.sourceView = view ?? top.view
            popover.sourceRect = view?.bounds ?? CGRect(x: top.view.bounds.midX, y: top.view.bounds.midY, width: 0, height: 0)
        }
        top.present(sheet, animated: true)
    }
}
