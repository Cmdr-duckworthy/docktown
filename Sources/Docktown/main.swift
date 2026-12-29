import AppKit
import Town

/// Shows the town, one art pixel to a point.
final class TownView: NSView {
    private(set) var town: Town
    private var previewEnds = Date.distantPast
    var progress: Progress {
        didSet {
            if let data = try? JSONEncoder().encode(progress) { UserDefaults.standard.set(data, forKey: "progress") }
        }
    }

    init() {
        let saved = UserDefaults.standard.data(forKey: "progress")
        progress = saved.flatMap { try? JSONDecoder().decode(Progress.self, from: $0) } ?? Progress()
        let now = TownView.now
        town = Town(progress: progress, hour: now.hour, day: now.day, seed: UInt64.random(in: 0...UInt64.max))
        super.init(frame: .zero)
        wantsLayer = true
        layer?.magnificationFilter = .nearest
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    static var now: (hour: Double, day: Int) {
        let date = Date(), calendar = Calendar.current
        let time = calendar.dateComponents([.hour, .minute], from: date)
        return (Double(time.hour ?? 12) + Double(time.minute ?? 0) / 60, calendar.ordinality(of: .day, in: .era, for: date) ?? 0)
    }

    /// Shows a finished age for a minute, without changing the real town.
    func preview(age: Int) {
        town.progress = progress.imagining(age: age)
        previewEnds = Date(timeIntervalSinceNow: 60)
    }

    func advance() {
        let now = TownView.now
        if Date() >= previewEnds { town.progress = progress }
        town.step(hour: now.hour, day: now.day)
        needsDisplay = true
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        guard let data = CGDataProvider(data: Data(town.pixels()) as CFData) else { return }
        layer?.contents = CGImage(
            width: Town.width, height: townHeight, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: Town.width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}

final class App: NSObject, NSApplicationDelegate, NSMenuItemValidation, NSMenuDelegate {
    let dock = Dock()
    var panel: NSPanel!
    var town: TownView!
    var statusItem: NSStatusItem!
    var staged: (version: String, app: URL)?
    var checking = false
    var updateItem: NSMenuItem!
    let ageItem = NSMenuItem(), coinItem = NSMenuItem(), buildMenu = NSMenu()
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
        town = TownView()
        panel.contentView = town
        place()
        panel.orderFrontRegardless()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.button?.image = NSImage(systemSymbolName: "house", accessibilityDescription: "Docktown")
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(ageItem)
        menu.addItem(coinItem)
        buildMenu.autoenablesItems = false
        menu.addItem(withTitle: "Build", action: nil, keyEquivalent: "").submenu = buildMenu
        let previews = NSMenu()
        for (age, name) in Progress.ages.enumerated() {
            let item = previews.addItem(withTitle: name, action: #selector(preview), keyEquivalent: "")
            item.target = self
            item.tag = age
        }
        menu.addItem(withTitle: "Preview for a Minute", action: nil, keyEquivalent: "").submenu = previews
        menu.addItem(.separator())
        for (title, action) in [("Hide Town", #selector(toggle)), ("Move Left", #selector(moveLeft)),
                                ("Move Right", #selector(moveRight))] {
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

        // Timers stop while the Mac sleeps, so only minutes with it on count.
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.town.progress.minute() }
        Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in self?.place() }
        Timer.scheduledTimer(withTimeInterval: 1 / Double(Town.framesPerSecond), repeats: true) { [weak self] _ in
            // Rests while hidden, covered or on a sleeping screen.
            guard let self, self.panel.occlusionState.contains(.visible) else { return }
            self.town.advance()
        }
    }

    /// Where the Dock should be, as tall as the town.
    func dockFrame(on screen: NSScreen?) -> NSRect {
        guard let screen else { return .zero }
        let nudge = UserDefaults.standard.double(forKey: "widthNudge")
        let width = min(screen.frame.width, max(200, dockWidth(items: dock.itemCount, tile: dock.tile, screen: screen.frame.width) + nudge))
        return NSRect(x: screen.frame.midX - width / 2, y: screen.visibleFrame.minY, width: width, height: stripHeight)
    }

    func place() {
        // The screen with a visible Dock, otherwise the primary one.
        guard let screen = NSScreen.screens.first(where: { $0.visibleFrame.minY > $0.frame.minY })
                ?? NSScreen.screens.first else { return }
        var frame = dockFrame(on: screen)
        if dock.autohides && dock.atBottom {
            revealed = dockRevealed(was: revealed, mouse: NSEvent.mouseLocation, screen: screen.frame,
                                    strip: frame, dockHeight: dock.height)
            frame.origin.y = screen.frame.minY + (revealed ? dock.height : 0)
        }
        frame.origin.x += townInset
        frame.size.width = CGFloat(Town.width)
        if panel.frame != frame {
            panel.setFrame(frame, display: true)
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let p = town.progress
        ageItem.title = p.next.map { "\(p.ageName), \($0.name) in \($0.hours) h" } ?? p.ageName
        coinItem.title = p.coins == 1 ? "1 coin" : "\(p.coins) coins"

        buildMenu.removeAllItems()
        func offer(_ title: String, _ price: Int, _ action: Selector, tag: Int = 0) {
            let item = buildMenu.addItem(withTitle: "\(title) (\(price) coins)", action: action, keyEquivalent: "")
            item.target = self
            item.tag = tag
            item.isEnabled = p.coins >= price
        }
        if let price = p.buildingPrice { offer("Next Building Now", price, #selector(build)) }
        for (i, extra) in Progress.extras.enumerated() where !p.extras.contains(extra.0) { offer(extra.0, extra.1, #selector(buy), tag: i) }
        if p.garden.count < Progress.gardenSize {
            buildMenu.addItem(.separator())
            for (i, flower) in Progress.flowers.enumerated() { offer("Plant a \(flower.0)", Progress.flowerPrice, #selector(plant), tag: i) }
        }
        if buildMenu.items.isEmpty { buildMenu.addItem(withTitle: "Everything is built for now", action: nil, keyEquivalent: "").isEnabled = false }
    }

    @objc func build() { town.progress.build() }
    @objc func buy(_ item: NSMenuItem) { town.progress.buy(Progress.extras[item.tag].0) }
    @objc func plant(_ item: NSMenuItem) { town.progress.plant(item.tag, day: TownView.now.day) }
    @objc func preview(_ item: NSMenuItem) { town.preview(age: item.tag) }

    @objc func toggle(_ item: NSMenuItem) {
        if panel.isVisible { panel.orderOut(nil) } else { panel.orderFrontRegardless() }
        item.title = panel.isVisible ? "Hide Town" : "Show Town"
    }

    func nudge(by amount: Double) {
        let key = "widthNudge"
        UserDefaults.standard.set(UserDefaults.standard.double(forKey: key) + amount, forKey: key)
        place()
    }

    // The Dock is centred, so a wider guess starts further left.
    @objc func moveLeft() { nudge(by: 10) }
    @objc func moveRight() { nudge(by: -10) }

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
    Town.check()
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
