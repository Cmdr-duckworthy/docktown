import AppKit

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
    var staged: (version: String, app: URL)?
    var checking = false
    var updateItem: NSMenuItem!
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
                                ("Narrower", #selector(narrower))] {
            menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
        }
        menu.addItem(.separator())
        updateItem = menu.addItem(withTitle: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        updateItem.target = self
        menu.addItem(withTitle: "Check Automatically", action: #selector(toggleAutomatic), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Docktown", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu

        UserDefaults.standard.register(defaults: ["automaticUpdates": true])
        checkAutomatically()
        Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { [weak self] _ in self?.checkAutomatically() }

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
    func checkAutomatically() {
        if UserDefaults.standard.bool(forKey: "automaticUpdates") { check(tellMe: false) }
    }

    @objc func toggleAutomatic() {
        let key = "automaticUpdates"
        UserDefaults.standard.set(!UserDefaults.standard.bool(forKey: key), forKey: key)
        checkAutomatically()
    }

    @objc func checkForUpdates() {
        guard let staged else { return check(tellMe: true) }
        do {
            try Update.install(staged.app, over: Bundle.main.bundleURL)
            Update.relaunch()
        } catch {
            self.staged = nil // download it again next time
            updateItem.title = "Check for Updates…"
            say("The update could not be installed", error.localizedDescription)
        }
    }

    /// Automatic checks stay quiet when there is nothing to do; the menu item reports back.
    func check(tellMe: Bool) {
        guard !checking, staged == nil else { return }
        checking = true
        Task { @MainActor in
            defer { checking = false }
            do {
                if let found = try await Update.download() {
                    staged = found
                    updateItem.title = "Restart to Update to \(found.version)"
                    if tellMe { say("Docktown \(found.version) is ready", "Choose Restart to Update in the menu.") }
                } else if tellMe {
                    say("You have the latest version", "This is Docktown \(Update.current).")
                }
            } catch {
                if tellMe { say("Could not update", error.localizedDescription) }
            }
        }
    }

    func say(_ title: String, _ text: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = text
        NSApp.activate(ignoringOtherApps: true)
        alert.runModal()
    }

    func validateMenuItem(_ item: NSMenuItem) -> Bool {
        if item.action == #selector(toggleAutomatic) {
            item.state = UserDefaults.standard.bool(forKey: "automaticUpdates") ? .on : .off
        }
        return true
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
    precondition(Update.newer("0.10.0", than: "0.9.3"))
    precondition(!Update.newer("0.1.0", than: "0.1.0"))
    precondition(Update.sum(for: "Docktown.zip", in: "aa  Docktown.dmg\nbb  Docktown.zip\n") == "bb")
    precondition(Update.sum(for: "Docktown.zip", in: "aa  Docktown.dmg\n") == nil)

    // Installing replaces the old app with the new one.
    let files = FileManager.default
    let root = files.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let old = root.appendingPathComponent("Old.app"), new = root.appendingPathComponent("New.app")
    for (app, text) in [(old, "old"), (new, "new")] {
        try! files.createDirectory(at: app, withIntermediateDirectories: true)
        try! text.write(to: app.appendingPathComponent("v"), atomically: true, encoding: .utf8)
    }
    try! Update.install(new, over: old)
    precondition((try? String(contentsOf: old.appendingPathComponent("v"), encoding: .utf8)) == "new")
    try? files.removeItem(at: root)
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
