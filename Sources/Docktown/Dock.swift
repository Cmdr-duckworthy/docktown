import AppKit
import Town

let stripHeight = CGFloat(townHeight)

/// Clear of the Dock's rounded corner.
let townInset: CGFloat = 24

// shortcut: macOS has no public API for the Dock's size, so it is estimated from the Dock's settings
// and nudged from the menu. Read it through Accessibility if the estimate is not good enough.
func dockWidth(items: Int, tile: CGFloat, screen: CGFloat) -> CGFloat {
    min(screen, max(200, CGFloat(items) * tile * 1.1 + tile))
}

/// The Dock reveals when the pointer hits the bottom edge and hides once it moves above the Dock.
func dockRevealed(was: Bool, mouse: NSPoint, screen: NSRect, strip: NSRect, dockHeight: CGFloat) -> Bool {
    guard screen.contains(NSPoint(x: mouse.x, y: max(mouse.y, screen.minY + 1))) else { return false }
    if was { return mouse.y <= screen.minY + dockHeight }
    return mouse.y <= screen.minY + 2 && mouse.x >= strip.minX && mouse.x <= strip.maxX
}

/// Whether the Mac's time zone is in the southern half of the world. macOS keeps the zone in step with
/// where the Mac is, so this needs no location permission.
func southern(_ zone: String) -> Bool {
    let places = ["Australia/", "Antarctica/", "Pacific/Auckland", "Pacific/Chatham", "Pacific/Fiji", "Pacific/Tongatapu", "Pacific/Apia", "Pacific/Noumea",
                  "Pacific/Port_Moresby", "Pacific/Guadalcanal", "Pacific/Efate", "Pacific/Tahiti", "Pacific/Easter", "America/Argentina/",
                  "America/Buenos_Aires", "America/Sao_Paulo", "America/Bahia", "America/Campo_Grande", "America/Cuiaba", "America/Santiago", "America/Punta_Arenas",
                  "America/Montevideo", "America/Asuncion", "America/La_Paz", "America/Lima", "Africa/Johannesburg", "Africa/Harare", "Africa/Maputo", "Africa/Lusaka",
                  "Africa/Windhoek", "Africa/Gaborone", "Africa/Luanda", "Africa/Maseru", "Africa/Mbabane", "Indian/Antananarivo", "Indian/Mauritius",
                  "Indian/Reunion", "Asia/Jakarta", "Asia/Makassar", "Asia/Dili"]
    return places.contains { zone.hasPrefix($0) }
}

struct Dock {
    let prefs = UserDefaults(suiteName: "com.apple.dock")

    var tile: CGFloat { CGFloat(prefs?.object(forKey: "tilesize") as? Double ?? 48) }
    var autohides: Bool { prefs?.bool(forKey: "autohide") ?? false }
    var atBottom: Bool { (prefs?.string(forKey: "orientation") ?? "bottom") == "bottom" }
    var height: CGFloat { tile + 20 }

    var itemCount: Int {
        func ids(_ key: String) -> [String] {
            (prefs?.array(forKey: key) as? [[String: Any]] ?? []).map {
                ($0["tile-data"] as? [String: Any])?["bundle-identifier"] as? String ?? ""
            }
        }
        let pinned = Set(ids("persistent-apps") + ["com.apple.finder"])
        let running = Set(NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(\.bundleIdentifier))
        let showRecents = prefs?.object(forKey: "show-recents") as? Bool ?? true
        let recents = showRecents ? Set(ids("recent-apps")) : []
        // +1 for the Trash
        return pinned.count + running.union(recents).subtracting(pinned).count + ids("persistent-others").count + 1
    }
}
