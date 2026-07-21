import Cocoa
import QuickLookThumbnailing

/// Renders Quick Look / Finder thumbnails for `.mms` packages.
///
/// Instead of a generic package icon, the thumbnail shows the system icon
/// for the document's *original* extension (e.g. `.xlsx`, `.psd`, any type),
/// with the MamaSync app icon badged in the bottom-right corner.
class ThumbnailProvider: QLThumbnailProvider {
    override func provideThumbnail(
        for request: QLFileThumbnailRequest,
        _ handler: @escaping (QLThumbnailReply?, Error?) -> Void
    ) {
        let originalExtension = Self.originalExtension(forPackageAt: request.fileURL)
        let size = request.maximumSize

        let reply = QLThumbnailReply(contextSize: size) {
            Self.draw(originalExtension: originalExtension, in: size)
            return true
        }

        handler(reply, nil)
    }

    /// The manifest is the source of truth for the original extension; the
    /// filename is only a fallback for packages that predate it or were
    /// otherwise renamed.
    private static func originalExtension(forPackageAt fileURL: URL) -> String? {
        let manifestURL = fileURL.appendingPathComponent("document.json")
        if let data = try? Data(contentsOf: manifestURL),
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let ext = json["originalExtension"] as? String,
           !ext.isEmpty {
            return ext
        }

        let nameWithoutMms = fileURL.deletingPathExtension().lastPathComponent
        let fallback = (nameWithoutMms as NSString).pathExtension
        return fallback.isEmpty ? nil : fallback
    }

    private static func draw(originalExtension: String?, in size: CGSize) {
        let icon = originalExtension.map { NSWorkspace.shared.icon(forFileType: $0) }
            ?? NSWorkspace.shared.icon(forFileType: "mms")
        icon.draw(in: CGRect(origin: .zero, size: size))

        guard let badge = NSImage(named: "BadgeIcon") else { return }
        let badgeSize = CGSize(width: size.width * 0.38, height: size.height * 0.38)
        let badgeRect = CGRect(
            x: size.width - badgeSize.width,
            y: 0,
            width: badgeSize.width,
            height: badgeSize.height
        )
        badge.draw(in: badgeRect, from: .zero, operation: .sourceOver, fraction: 1.0)
    }
}
