import Cocoa
import QuickLookUI
import UniformTypeIdentifiers

/// Renders the Quick Look (space bar) preview for `.mms` packages: a plain,
/// non-technical summary of the document — when it was last saved, by whom,
/// its size, how many saved versions exist, and when the oldest one was —
/// plus the MamaSync brand and the system icon for the document's original
/// file type.
class PreviewProvider: QLPreviewProvider, QLPreviewingController {
    private struct CommitRecord: Decodable {
        let createdAt: String
        let author: String
        let size: Int
    }

    private struct Summary {
        let lastModified: Date?
        let author: String
        let sizeInBytes: Int
        let versionCount: Int
        let oldestVersion: Date?
    }

    func providePreview(
        for request: QLFilePreviewRequest,
        completionHandler handler: @escaping (QLPreviewReply?, Error?) -> Void
    ) {
        let packageURL = request.fileURL
        let summary = Self.readSummary(packageURL: packageURL)
        let originalExtension = Self.originalExtension(forPackageAt: packageURL)

        let contentSize = CGSize(width: 820, height: 480)
        let reply = QLPreviewReply(dataOfContentType: .html, contentSize: contentSize) { replyToUpdate in
            let originalType = originalExtension.flatMap { UTType(filenameExtension: $0) } ?? .data
            let originalIcon = NSWorkspace.shared.icon(for: originalType)
            let originalIconData = Self.pngData(for: originalIcon, size: CGSize(width: 256, height: 256))

            if let appIconURL = Bundle(for: PreviewProvider.self).url(
                forResource: "AppIcon",
                withExtension: "png"
            ), let appIconData = try? Data(contentsOf: appIconURL) {
                replyToUpdate.attachments["appIcon"] = QLPreviewReplyAttachment(
                    data: appIconData,
                    contentType: .png
                )
            }
            if !originalIconData.isEmpty {
                replyToUpdate.attachments["originalIcon"] = QLPreviewReplyAttachment(
                    data: originalIconData,
                    contentType: .png
                )
            }
            replyToUpdate.stringEncoding = .utf8

            let html = Self.renderHTML(summary: summary)
            return html.data(using: .utf8) ?? Data()
        }

        handler(reply, nil)
    }

    private static func readSummary(packageURL: URL) -> Summary {
        let commitsDirectory = packageURL.appendingPathComponent("commits")
        let decoder = JSONDecoder()

        let names = (try? FileManager.default.contentsOfDirectory(atPath: commitsDirectory.path)) ?? []
        let commits: [CommitRecord] = names.compactMap { name in
            guard name.hasSuffix(".json") else { return nil }
            guard let data = try? Data(contentsOf: commitsDirectory.appendingPathComponent(name)) else { return nil }
            return try? decoder.decode(CommitRecord.self, from: data)
        }

        let dated = commits.map { ($0, parseISO8601($0.createdAt)) }
        let newest = dated.max { (lhs, rhs) in (lhs.1 ?? .distantPast) < (rhs.1 ?? .distantPast) }
        let oldestDate = dated.compactMap(\.1).min()

        return Summary(
            lastModified: newest?.1,
            author: newest?.0.author ?? "—",
            sizeInBytes: newest?.0.size ?? 0,
            versionCount: commits.count,
            oldestVersion: oldestDate
        )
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

    /// Dart's `DateTime.toIso8601String()` emits microsecond precision
    /// (6 fractional digits), which `ISO8601DateFormatter` won't parse, so
    /// dates are read to whole-second precision only — plenty for display.
    private static func parseISO8601(_ string: String) -> Date? {
        let base = string.split(separator: ".").first.map(String.init) ?? string
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss"
        formatter.timeZone = TimeZone(identifier: "UTC")
        formatter.locale = Locale(identifier: "en_US_POSIX")
        return formatter.date(from: base)
    }

    private static func pngData(for icon: NSImage, size: CGSize) -> Data {
        let image = NSImage(size: size)
        image.lockFocus()
        icon.draw(in: CGRect(origin: .zero, size: size))
        image.unlockFocus()

        guard let tiff = image.tiffRepresentation,
              let rep = NSBitmapImageRep(data: tiff),
              let png = rep.representation(using: .png, properties: [:]) else {
            return Data()
        }
        return png
    }

    private static func renderHTML(summary: Summary) -> String {
        let lastModifiedText = formatDateTime(summary.lastModified)
        let oldestVersionText = formatDate(summary.oldestVersion)
        let sizeText = ByteCountFormatter.string(fromByteCount: Int64(summary.sizeInBytes), countStyle: .file)
        let versionsText = summary.versionCount == 1 ? "1 version" : "\(summary.versionCount) versions"

        return """
        <!DOCTYPE html>
        <html>
        <head>
        <meta charset="utf-8">
        <style>
          html, body {
            margin: 0;
            padding: 0;
            width: 100%;
            height: 100%;
            background: #1c1c1e;
            font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
            color: #f2f2f2;
          }
          .container {
            box-sizing: border-box;
            width: 100%;
            height: 100%;
            padding: 44px 52px;
            display: flex;
            flex-direction: column;
            justify-content: space-between;
          }
          .top-row {
            display: flex;
            justify-content: space-between;
            align-items: flex-start;
          }
          .metadata {
            display: flex;
            flex-direction: column;
            gap: 14px;
            font-size: 23px;
          }
          .metadata .label {
            color: #9a9a9e;
          }
          .brand {
            display: flex;
            align-items: center;
            gap: 12px;
            flex-shrink: 0;
          }
          .brand span {
            font-size: 21px;
            font-weight: 600;
            color: #f2f2f2;
          }
          .brand img {
            width: 34px;
            height: 34px;
            border-radius: 8px;
          }
          hr {
            border: none;
            border-top: 1px solid #3a3a3c;
            margin: 32px 0;
            width: 45%;
          }
          .versions {
            display: flex;
            flex-direction: column;
            gap: 12px;
            font-size: 21px;
            color: #d0d0d3;
          }
          .bottom-row {
            display: flex;
            justify-content: flex-end;
          }
          .bottom-row img {
            width: 100px;
            height: 100px;
          }
        </style>
        </head>
        <body>
          <div class="container">
            <div>
              <div class="top-row">
                <div class="metadata">
                  <div><span class="label">Last modified: </span>\(lastModifiedText)</div>
                  <div><span class="label">By </span>\(summary.author)</div>
                  <div>\(sizeText)</div>
                </div>
                <div class="brand">
                  <span>MamaSync</span>
                  <img src="cid:appIcon">
                </div>
              </div>
              <hr>
              <div class="versions">
                <div>\(versionsText)</div>
                <div><span class="label">Oldest version: </span>\(oldestVersionText)</div>
              </div>
            </div>
            <div class="bottom-row">
              <img src="cid:originalIcon">
            </div>
          </div>
        </body>
        </html>
        """
    }

    private static func formatDateTime(_ date: Date?) -> String {
        guard let date else { return "—" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private static func formatDate(_ date: Date?) -> String {
        guard let date else { return "—" }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}
