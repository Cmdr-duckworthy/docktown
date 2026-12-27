import AppKit
import Sparkle

/// Placeholder for the town: a strip of grass and an outline, so the position can be checked by eye.
final class StripView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        NSColor.systemGreen.setFill()
        NSRect(x: 0, y: 0, width: bounds.width, height: 8).fill()
        let outline = NSBezierPath(rect: bounds.insetBy(dx: 1, dy: 1))
        outline.setLineDash([6, 4], count: 2, phase: 0)
        NSColor.systemGreen.withAlphaComponent(0.6).setStroke()
        outline.stroke()
    }
}

final class App: NSObject, NSApplicationDelegate, NSMenuItemValidation {
    let dock = Dock()
    var panel: NSPanel!
    var statusItem: NSStatusItem!
    var updater: SPUStandardUpdaterController?
    var revealed = false

    func applicationDidFinishLaunching(_ note: Notification) {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar // above the Dock
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true // nothing to click yet
        panel.contentView = StripView()
        place()
        panel.orderFrontRegardless()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "house", accessibilityDescription: "Docktown")
        let menu = NSMenu()
        for (title, action) in [("Hide Town", #selector(toggle)), ("Wider", #selector(wider)),
                                ("Narrower", #selector(narrower)), ("Check for Updates…", #selector(checkForUpdates))] {
            menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
        }
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Docktown", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu

        // Builds without a signing key (see README) have no updater.
        if Bundle.main.object(forInfoDictionaryKey: "SUPublicEDKey") != nil {
            updater = SPUStandardUpdaterController(startingUpdater: true, updaterDelegate: nil, userDriverDelegate: nil)
            updater?.updater.checkForUpdatesInBackground()
        }

        Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.place() }
    }

    func place() {
        // The screen with a visible Dock, otherwise the primary one.
        guard let screen = NSScreen.screens.first(where: { $0.visibleFrame.minY > $0.frame.minY })
                ?? NSScreen.screens.first else { return }
        let nudge = UserDefaults.standard.double(forKey: "widthNudge")
        let width = min(screen.frame.width, max(200, dockWidth(items: dock.itemCount, tile: dock.tile, screen: screen.frame.width) + nudge))
        var frame = NSRect(x: screen.frame.midX - width / 2, y: screen.visibleFrame.minY, width: width, height: stripHeight)
        if dock.autohides && dock.atBottom {
            revealed = dockRevealed(was: revealed, mouse: NSEvent.mouseLocation, screen: screen.frame,
                                    strip: frame, dockHeight: dock.height)
            frame.origin.y = screen.frame.minY + (revealed ? dock.height : 0)
        }
        if panel.frame != frame {
            panel.setFrame(frame, display: true)
        }
    }

    @objc func toggle(_ item: NSMenuItem) {
        if panel.isVisible { panel.orderOut(nil) } else { panel.orderFrontRegardless() }
        item.title = panel.isVisible ? "Hide Town" : "Show Town"
    }

    func nudge(by amount: Double) {
        let key = "widthNudge"
        UserDefaults.standard.set(UserDefaults.standard.double(forKey: key) + amount, forKey: key)
        place()
    }

    @objc func wider() { nudge(by: 20) }
    @objc func narrower() { nudge(by: -20) }
    @objc func checkForUpdates() { updater?.checkForUpdates(nil) }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        item.action != #selector(checkForUpdates) || updater != nil
    }
}

func selfTest() {
    precondition(dockWidth(items: 10, tile: 50, screen: 1440) == 600)
    precondition(dockWidth(items: 100, tile: 50, screen: 1440) == 1440)
    precondition(dockWidth(items: 0, tile: 16, screen: 1440) == 200)
    let screen = NSRect(x: 0, y: 0, width: 1440, height: 900)
    let strip = NSRect(x: 420, y: 0, width: 600, height: stripHeight)
    func revealed(_ was: Bool, _ x: CGFloat, _ y: CGFloat) -> Bool {
        dockRevealed(was: was, mouse: NSPoint(x: x, y: y), screen: screen, strip: strip, dockHeight: 70)
    }
    precondition(revealed(false, 700, 0))
    precondition(!revealed(false, 100, 0))
    precondition(!revealed(false, 700, 40))
    precondition(revealed(true, 700, 40))
    precondition(!revealed(true, 700, 90))
    print("selftest ok")
}

if CommandLine.arguments.contains("--selftest") {
    selfTest()
} else {
    let app = NSApplication.shared
    let delegate = App()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
