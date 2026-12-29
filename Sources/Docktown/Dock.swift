import AppKit
import Town

let stripHeight = CGFloat(townHeight)

/// Clear of the Dock's rounded corner.
let townInset: CGFloat = 24

/// About a third of the Dock, within the sizes the town is drawn for.
func townWidth(dock: CGFloat) -> Int { min(360, max(240, Int(dock / 3))) }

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
