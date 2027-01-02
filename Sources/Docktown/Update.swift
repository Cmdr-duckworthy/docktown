import AppKit
import CryptoKit

/// Updates the way Ferry does: ask GitHub for the latest release, download it in the
/// background, check it against SHA256SUMS, and install only when the person chooses to.
enum Update {
    static let repo = "Cmdr-duckworthy/docktown"
    static let asset = "Docktown.zip"

    struct Release: Decodable {
        struct Asset: Decodable {
            let name: String
            let browser_download_url: URL
        }
        let tag_name: String
        let assets: [Asset]
        var version: String { String(tag_name.drop { $0 == "v" }) }
    }

    struct Failure: LocalizedError {
        let errorDescription: String?
        init(_ text: String) { errorDescription = text }
    }

    static var current: String { Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0" }

    static func newer(_ latest: String, than current: String) -> Bool {
        latest.compare(current, options: .numeric) == .orderedDescending
    }

    /// The checksum for `name` in `sha256sum` output.
    static func sum(for name: String, in sums: String) -> String? {
        for line in sums.split(separator: "\n") {
            let parts: [Substring] = line.split(separator: " ")
            if parts.count == 2 && String(parts[1]) == name { return String(parts[0]) }
        }
        return nil
    }

    /// Why this copy cannot replace itself, or nil if it can.
    static var problem: String? {
        let app = Bundle.main.bundleURL
        let message = "Move Docktown into your Applications folder, then open it from there."
        guard app.pathExtension == "app", !app.path.contains("/AppTranslocation/") else { return message }
        let folder = app.deletingLastPathComponent().path
        return FileManager.default.isWritableFile(atPath: folder) ? nil : message
    }

    private static func fetch(_ url: URL) async throws -> Data {
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw Failure("Couldn't reach GitHub.") }
        return data
    }

    private static func run(_ tool: String, _ arguments: [String]) throws {
        let process = try Process.run(URL(fileURLWithPath: tool), arguments: arguments)
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw Failure("The downloaded update is damaged.") }
    }

    /// Returns the newer release's version and its unpacked app, or nil if this is the latest.
    static func download() async throws -> (version: String, app: URL)? {
        let latest = URL(string: "https://api.github.com/repos/\(repo)/releases/latest")!
        let release = try JSONDecoder().decode(Release.self, from: try await fetch(latest))
        guard newer(release.version, than: current) else { return nil }
        if let problem { throw Failure(problem) }

        let prefix = "https://github.com/\(repo)/releases/download/"
        func url(_ name: String) throws -> URL {
            guard let found = release.assets.first(where: { $0.name == name })?.browser_download_url,
                  found.absoluteString.hasPrefix(prefix) else { throw Failure("The new version isn't ready to download yet.") }
            return found
        }
        let zip = try await fetch(try url(asset))
        let sums = String(decoding: try await fetch(try url("SHA256SUMS")), as: UTF8.self)
        let hash = SHA256.hash(data: zip).map { String(format: "%02x", $0) }.joined()
        guard sum(for: asset, in: sums) == hash else { throw Failure("The download didn't match its checksum.") }

        // Same volume as the app, so the swap is a rename.
        let folder = try FileManager.default.url(for: .itemReplacementDirectory, in: .userDomainMask,
                                                 appropriateFor: Bundle.main.bundleURL, create: true)
        let file = folder.appendingPathComponent(asset)
        try zip.write(to: file)
        try run("/usr/bin/ditto", ["-x", "-k", file.path, folder.path])
        let app = folder.appendingPathComponent("Docktown.app")
        try run("/usr/bin/codesign", ["--verify", "--deep", "--strict", app.path])
        return (release.version, app)
    }

    static func install(_ new: URL, over old: URL) throws {
        _ = try FileManager.default.replaceItemAt(old, withItemAt: new)
    }

    /// Opens the app again once this copy has quit.
    static func relaunch() {
        let script = #"while kill -0 "$1" 2>/dev/null; do sleep 0.2; done; open "$2""#
        _ = try? Process.run(URL(fileURLWithPath: "/bin/sh"), arguments:
            ["-c", script, "sh", String(ProcessInfo.processInfo.processIdentifier), Bundle.main.bundlePath])
        DispatchQueue.main.async { NSApp.terminate(nil) }
    }
}
