import AppKit
import Town

let stripHeight = CGFloat(townHeight)

/// Clear of the Dock's rounded corner.
let townInset: CGFloat = 20

// shortcut: macOS has no public API for the Dock's place, so these copy how it lays itself out, as measured
// on macOS 15 and 26. Minimised windows and spacers are not counted; Move Left and Move Right cover those.

/// How much room one icon takes. The Dock shrinks its icons when they would not fit on the screen.
/// `units` is the number of icons, with a separator counting as 0.45.
func dockPitch(units: CGFloat, tile: CGFloat, screen: CGFloat) -> CGFloat {
    min(tile + (tile < 46 ? 2 : 4), screen / (units + 1.86))
}

func dockWidth(units: CGFloat, tile: CGFloat, screen: CGFloat, glass: Bool) -> CGFloat {
    let pitch = dockPitch(units: units, tile: tile, screen: screen)
    return pitch * units + (glass && pitch > 48 ? 16 : 6)
}

/// From the bottom of the screen to the Dock's top edge.
func dockTop(pitch: CGFloat, glass: Bool) -> CGFloat {
    pitch + (glass ? (pitch > 48 ? 21 : 17) : pitch > 48 ? 16 : 14)
}

/// Half steps keep the pixels even on a Retina screen, where a point is two pixels.
let townScales = [0.5, 1, 1.5, 2]

/// The largest scale that keeps the town on the Dock.
func largestScale(dockWidth: CGFloat) -> Double {
    townScales.last { CGFloat(Town.width) * $0 <= dockWidth - 2 * townInset } ?? townScales[0]
}

func dockRevealed(was: Bool, mouse: NSPoint, screen: NSRect, top: CGFloat) -> Bool {
    mouse.x >= screen.minX && mouse.x <= screen.maxX && mouse.y <= (was ? top : screen.minY + 2)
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

    var tile: CGFloat { CGFloat(prefs?.object(forKey: "tilesize") as? Double ?? 64) }
    var autohides: Bool { prefs?.bool(forKey: "autohide") ?? false }
    var atBottom: Bool { (prefs?.string(forKey: "orientation") ?? "bottom") == "bottom" }
    /// The rounder Dock that came with macOS 26.
    var glass: Bool { if #available(macOS 26, *) { return true } else { return false } }

    /// Whether the Dock is showing. macOS takes its window off the screen while it is hidden, and it can hide by
    /// setting or in a full-screen app. The window goes only after the Dock has slid away, and macOS 26 can keep it,
    /// so where the Dock hides the pointer counts too: touching the bottom edge shows it, moving above it hides it.
    func shows(was: Bool, screen: NSRect, top: CGFloat) -> Bool {
        let windows = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[CFString: Any]] ?? []
        let pid = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first?.processIdentifier
        let layers = windows.map { ($0[kCGWindowOwnerPID] as? pid_t, $0[kCGWindowLayer] as? Int ?? 0) }
        // The Dock's own level is 20, or up to 27 while desktops slide past.
        guard layers.contains(where: { $0.0 == pid && (20...27).contains($0.1) }) else { return false }
        // A full-screen app has neither a menu bar nor desktop icons.
        let desktop = [CGWindowLevelForKey(.mainMenuWindow), CGWindowLevelForKey(.desktopIconWindow)].map(Int.init)
        let hides = autohides || !layers.contains { desktop.contains($0.1) }
        return !hides || dockRevealed(was: was, mouse: NSEvent.mouseLocation, screen: screen, top: top)
    }

    func width(on screen: CGFloat) -> CGFloat { dockWidth(units: units, tile: tile, screen: screen, glass: glass) }
    func top(on screen: CGFloat) -> CGFloat { dockTop(pitch: dockPitch(units: units, tile: tile, screen: screen), glass: glass) }

    var units: CGFloat {
        func ids(_ key: String) -> [String] {
            (prefs?.array(forKey: key) as? [[String: Any]] ?? []).map {
                ($0["tile-data"] as? [String: Any])?["bundle-identifier"] as? String ?? ""
            }
        }
        let pinned = ids("persistent-apps") + ["com.apple.finder"]
        let running = Set(NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular }
            .compactMap(\.bundleIdentifier))
        let showRecents = prefs?.object(forKey: "show-recents") as? Bool ?? true
        let others = running.union(showRecents ? ids("recent-apps") : []).subtracting(pinned).count
        // The Trash, and a separator before the folders. Recent apps get a separator of their own.
        return CGFloat(pinned.count + others + ids("persistent-others").count + 1) + (showRecents && others > 0 ? 0.9 : 0.45)
    }
}
