import Foundation
import Town

/// The folder that two linked towns share. A traveller is a file in it until the other town lets them in.
enum Mail {
    static var reachable = true

    static var folder: URL? {
        get { UserDefaults.standard.string(forKey: "sharedFolder").map { URL(fileURLWithPath: $0, isDirectory: true) } }
        set { UserDefaults.standard.set(newValue?.path, forKey: "sharedFolder") }
    }

    /// The day somebody last left, and their file, so that nobody else sets out while it is still waiting.
    static var lastTrip: Int { UserDefaults.standard.integer(forKey: "lastTrip") }
    static var lastFile: String { UserDefaults.standard.string(forKey: "lastFile") ?? "" }

    static func read(_ url: URL) -> Postcard? {
        (try? FileHandle(forReadingFrom: url).read(upToCount: 4096)).flatMap(Postcard.read)
    }

    static func fileName(_ id: String) -> String { "\(id).\(Postcard.fileExtension)" }

    static func send(_ postcard: Postcard, to folder: URL) throws {
        try write(postcard, to: folder)
        UserDefaults.standard.set(TownView.now.day, forKey: "lastTrip")
        UserDefaults.standard.set(fileName(postcard.id), forKey: "lastFile")
    }

    private static func write(_ postcard: Postcard, to folder: URL) throws {
        let data = try JSONEncoder().encode(postcard)
        guard Postcard.read(data) != nil else { throw CocoaError(.fileWriteUnknown, userInfo: [NSLocalizedDescriptionKey: "That note is too long. Try a shorter one."]) }
        try data.write(to: folder.appendingPathComponent(fileName(postcard.id)), options: .atomic)
    }

    /// Every traveller's file in the folder, and the postcards that are new here. Nil when the folder can't be read.
    static func look(in folder: URL, known: Set<String>) -> (names: Set<String>, arrived: [(URL, Postcard)])? {
        guard let files = try? FileManager.default.contentsOfDirectory(atPath: folder.path) else { return nil }
        var names: Set<String> = [], arrived: [(URL, Postcard)] = []
        for file in files {
            // macOS 13 shows a file that is still in iCloud as ".name.icloud".
            let away = file.hasPrefix(".") && file.hasSuffix(".icloud"), name = away ? String(file.dropFirst().dropLast(7)) : file
            let url = folder.appendingPathComponent(name)
            guard !name.hasPrefix("."), url.pathExtension == Postcard.fileExtension else { continue }
            names.insert(name)
            guard !known.contains(url.deletingPathExtension().lastPathComponent) else { continue }
            if away {
                try? FileManager.default.startDownloadingUbiquitousItem(at: url)
            } else if let postcard = read(url), !known.contains(postcard.id) {
                arrived.append((url, postcard))
            }
        }
        return (names, arrived)
    }

    static func check() {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        precondition(look(in: folder, known: []) == nil)
        try! FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let postcard = Postcard(name: "Wren", town: "Riverbend", note: "Dinner?")
        try! write(postcard, to: folder)
        for other in ["notes.txt", ".away.docktown.icloud", "broken.docktown"] { try! Data("x".utf8).write(to: folder.appendingPathComponent(other)) }
        let there = look(in: folder, known: [])!, here = look(in: folder, known: [postcard.id])!
        precondition(there.arrived.map(\.1) == [postcard] && here.arrived.isEmpty, "only the other town lets them in")
        precondition(here.names == [fileName(postcard.id), "away.docktown", "broken.docktown"])
        try! FileManager.default.removeItem(at: there.arrived[0].0)
        precondition(look(in: folder, known: [])!.arrived.isEmpty)
    }
}
