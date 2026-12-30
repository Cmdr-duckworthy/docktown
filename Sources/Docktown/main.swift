import AppKit
import EventKit
import Town

/// Shows the town, one art pixel to a point.
final class TownView: NSView {
    private(set) var town: Town
    var occasions: Set<Occasion> = []
    private var preview: (town: Town, now: Moment?, ends: Date)?
    var progress: Growth {
        didSet {
            if let data = try? JSONEncoder().encode(progress) { UserDefaults.standard.set(data, forKey: "progress") }
        }
    }

    init() {
        let saved = UserDefaults.standard.data(forKey: "progress")
        progress = saved.flatMap { try? JSONDecoder().decode(Growth.self, from: $0) } ?? Growth()
        let now = TownView.now
        town = Town(progress: progress, now: now, seed: UInt64.random(in: 0...UInt64.max))
        super.init(frame: .zero)
        wantsLayer = true
        layer?.magnificationFilter = .nearest
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    static var now: Moment {
        let date = Date(), calendar = Calendar(identifier: .gregorian)
        let time = calendar.dateComponents([.hour, .minute], from: date)
        let zone = TimeZone.autoupdatingCurrent.identifier // macOS moves this along when the Mac travels
        var now = Moment(hour: Double(time.hour ?? 12) + Double(time.minute ?? 0) / 60, day: calendar.ordinality(of: .day, in: .era, for: date) ?? 0,
                      dayOfYear: calendar.ordinality(of: .day, in: .year, for: date) ?? 1, southern: southern(zone))
        now.place = Place(zone: zone)
        return now
    }

    /// Shows a finished age, or another day, for a minute. The real town waits meanwhile.
    func preview(age: Int? = nil, now: Moment? = nil, place: Place? = nil) {
        var now = now
        now?.place = place ?? TownView.now.place
        let shown = Town(progress: age.map(progress.imagining) ?? progress, now: now ?? TownView.now)
        preview = (shown, now, Date(timeIntervalSinceNow: 60))
    }

    func advance() {
        var now = TownView.now
        now.occasions = occasions
        if let ends = preview?.ends, Date() >= ends { preview = nil }
        if preview != nil {
            preview!.town.step(preview!.now ?? now)
        } else {
            town.progress = progress
            town.step(now)
        }
        needsDisplay = true
    }

    override var wantsUpdateLayer: Bool { true }

    override func updateLayer() {
        guard let data = CGDataProvider(data: Data((preview?.town ?? town).pixels()) as CFData) else { return }
        layer?.contents = CGImage(
            width: Town.width, height: townHeight, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: Town.width * 4,
            space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
            provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}

/// One of the town's houses on stumps, in the menu bar's own colour.
let menuIcon: NSImage = {
    let rows = ["...###########..",
                "..#############.",
                ".###############",
                "..#...........#.",
                "..#.##.##..##.#.",
                "..#.##.##..##.#.",
                "..#....##.....#.",
                "..#.#.#..#.#.##.",
                "..#############.",
                "..#..#.##.#...#.",
                "..#..#..###...#.",
                "..#..#....##..#."]
    let image = NSImage(size: NSSize(width: 16, height: 12), flipped: true) { _ in
        NSColor.black.setFill()
        for (y, row) in rows.enumerated() { for (x, dot) in row.enumerated() where dot == "#" { NSRect(x: x, y: y, width: 1, height: 1).fill() } }
        return true
    }
    image.isTemplate = true
    image.accessibilityDescription = "Docktown"
    return image
}()

final class App: NSObject, NSApplicationDelegate, NSMenuItemValidation, NSMenuDelegate {
    let dock = Dock()
    var panel: NSPanel!
    var town: TownView!
    var statusItem: NSStatusItem!
    var staged: (version: String, app: URL)?
    var checking = false
    var updateItem: NSMenuItem!
    let ageItem = NSMenuItem(), coinItem = NSMenuItem(), todayItem = NSMenuItem(), buildMenu = NSMenu(), birthdayMenu = NSMenu()
    let birthdays = Birthdays()
    var dockShows = true, target = NSRect.zero, slides = Date.distantPast
    var largest = 1.0

    func applicationDidFinishLaunching(_ note: Notification) {
        UserDefaults.standard.register(defaults: ["automaticUpdates": true, "townScale": 1])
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
        statusItem.button?.image = menuIcon
        let menu = NSMenu()
        menu.delegate = self
        menu.addItem(ageItem)
        menu.addItem(coinItem)
        menu.addItem(todayItem)
        buildMenu.autoenablesItems = false
        menu.addItem(withTitle: "Build", action: nil, keyEquivalent: "").submenu = buildMenu
        let previews = NSMenu()
        for (age, name) in Growth.ages.enumerated() {
            let item = previews.addItem(withTitle: name, action: #selector(preview), keyEquivalent: "")
            item.target = self
            item.tag = age
        }
        previews.addItem(.separator())
        for (i, scene) in Moment.previews.enumerated() {
            let item = previews.addItem(withTitle: scene.name, action: #selector(previewScene), keyEquivalent: "")
            item.target = self
            item.tag = i
        }
        previews.addItem(.separator())
        for (i, place) in Place.allCases.enumerated() {
            let item = previews.addItem(withTitle: place.rawValue, action: #selector(previewPlace), keyEquivalent: "")
            item.target = self
            item.tag = i
        }
        menu.addItem(withTitle: "Birthdays", action: nil, keyEquivalent: "").submenu = birthdayMenu
        menu.addItem(withTitle: "Preview for a Minute", action: nil, keyEquivalent: "").submenu = previews
        menu.addItem(.separator())
        for (title, action) in [("Hide Town", #selector(toggle)), ("Move Left", #selector(moveLeft)),
                                ("Move Right", #selector(moveRight))] {
            menu.addItem(withTitle: title, action: action, keyEquivalent: "").target = self
        }
        let scales = NSMenu()
        for (i, scale) in townScales.enumerated() {
            let item = scales.addItem(withTitle: "\(Int(scale * 100))%", action: #selector(rescale), keyEquivalent: "")
            item.target = self
            item.tag = i
        }
        menu.addItem(withTitle: "UI Scale", action: nil, keyEquivalent: "").submenu = scales
        menu.addItem(.separator())
        updateItem = menu.addItem(withTitle: "Check for Updates…", action: #selector(checkForUpdates), keyEquivalent: "")
        updateItem.target = self
        menu.addItem(withTitle: "Check Automatically", action: #selector(toggleAutomatic), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Docktown", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        statusItem.menu = menu

        checkAutomatically()
        Timer.scheduledTimer(withTimeInterval: 6 * 3600, repeats: true) { [weak self] _ in self?.checkAutomatically() }

        // Timers stop while the Mac sleeps, so only minutes with it on count.
        Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            self?.town.progress.minute()
            self?.celebrate()
        }
        if birthdays.usesCalendar { birthdays.ask() }
        celebrate()
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in self?.place() }
        Timer.scheduledTimer(withTimeInterval: 1 / Double(Town.framesPerSecond), repeats: true) { [weak self] _ in
            // Rests while hidden, covered or on a sleeping screen.
            guard let self, self.panel.occlusionState.contains(.visible) else { return }
            self.town.advance()
        }
    }

    /// Where the Dock should be, as tall as the town.
    /// The space macOS keeps for a visible Dock ends 1 to 3 points above the Dock itself.
    func dockFrame(on screen: NSScreen?) -> NSRect {
        guard let screen else { return .zero }
        let sink: CGFloat = screen.visibleFrame.minY > screen.frame.minY ? 3 : 0
        let nudge = UserDefaults.standard.double(forKey: "dockNudge")
        let width = min(screen.frame.width, dock.width(on: screen.frame.width) + nudge)
        return NSRect(x: screen.frame.midX - width / 2, y: screen.visibleFrame.minY - sink, width: width, height: stripHeight)
    }

    func place() {
        // The screen with a visible Dock, otherwise the primary one.
        guard let screen = NSScreen.screens.first(where: { $0.visibleFrame.minY > $0.frame.minY })
                ?? NSScreen.screens.first else { return }
        var frame = dockFrame(on: screen)
        if dock.atBottom {
            let top = screen.frame.minY + dock.top(on: screen.frame.width)
            dockShows = dock.shows(was: dockShows, screen: screen.frame, top: top)
            if !dockShows {
                frame.origin.y = screen.frame.minY
            } else if dock.autohides {
                frame.origin.y = top - 2
            }
        }
        largest = largestScale(dockWidth: frame.width)
        let scale = min(UserDefaults.standard.double(forKey: "townScale"), largest)
        frame.origin.x += townInset
        frame.size = NSSize(width: CGFloat(Town.width) * scale, height: stripHeight * scale)
        if frame != target && frame.origin.y != target.origin.y && target != .zero {
            // Slide with the Dock.
            slides = Date(timeIntervalSinceNow: 0.3)
            NSAnimationContext.runAnimationGroup { $0.duration = 0.25; panel.animator().setFrame(frame, display: true) }
        } else if panel.frame != frame && Date() > slides {
            panel.setFrame(frame, display: true)
        }
        target = frame
    }

    func celebrate() {
        birthdays.look()
        town.occasions = Occasion.on(Date(), zone: .autoupdatingCurrent).union(birthdays.today.isEmpty ? [] : [.birthday])
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let p = town.progress
        ageItem.title = p.next.map { "\(p.ageName), \($0.name) in \($0.hours) h" } ?? p.ageName
        coinItem.title = p.coins == 1 ? "1 coin" : "\(p.coins) coins"
        todayItem.title = "Today: " + birthdays.today.joined(separator: ", ")
        todayItem.isHidden = birthdays.today.isEmpty

        birthdayMenu.removeAllItems()
        let fromCalendar = birthdayMenu.addItem(withTitle: "Use My Calendar", action: #selector(toggleCalendar), keyEquivalent: "")
        fromCalendar.target = self
        fromCalendar.state = birthdays.usesCalendar && birthdays.allowed ? .on : .off
        birthdayMenu.addItem(withTitle: "Add a Birthday…", action: #selector(addBirthday), keyEquivalent: "").target = self
        if !birthdays.typed.isEmpty { birthdayMenu.addItem(.separator()) }
        for (i, b) in birthdays.typed.enumerated() {
            let item = birthdayMenu.addItem(withTitle: "Remove \(b.name) (\(b.day) \(Calendar.current.shortMonthSymbols[b.month - 1]))", action: #selector(removeBirthday), keyEquivalent: "")
            item.target = self
            item.tag = i
        }

        buildMenu.removeAllItems()
        func offer(_ title: String, _ price: Int, _ action: Selector, tag: Int = 0) {
            let item = buildMenu.addItem(withTitle: "\(title) (\(price) coins)", action: action, keyEquivalent: "")
            item.target = self
            item.tag = tag
            item.isEnabled = p.coins >= price
        }
        if let price = p.buildingPrice { offer("Next Building Now", price, #selector(build)) }
        for (i, extra) in Growth.extras.enumerated() where !p.extras.contains(extra.0) { offer(extra.0, extra.1, #selector(buy), tag: i) }
        if p.garden.count < Growth.gardenSize {
            buildMenu.addItem(.separator())
            for (i, flower) in Growth.flowers.enumerated() { offer("Plant a \(flower.0)", Growth.flowerPrice, #selector(plant), tag: i) }
        }
        if buildMenu.items.isEmpty { buildMenu.addItem(withTitle: "Everything is built for now", action: nil, keyEquivalent: "").isEnabled = false }
    }

    @objc func toggleCalendar() {
        if birthdays.usesCalendar && birthdays.allowed {
            birthdays.usesCalendar = false
        } else {
            birthdays.usesCalendar = true
            if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
                birthdays.ask()
            } else if !birthdays.allowed {
                say("Docktown can't see your calendar", "Turn it on in System Settings > Privacy & Security > Calendars, with full access. Or add birthdays by hand.")
            }
        }
        celebrate()
    }

    @objc func addBirthday() {
        let name = NSTextField(frame: NSRect(x: 0, y: 32, width: 220, height: 24)), date = NSDatePicker(frame: NSRect(x: 0, y: 0, width: 220, height: 26))
        name.placeholderString = "Name"
        date.datePickerElements = .yearMonthDay
        date.dateValue = Date()
        let fields = NSView(frame: NSRect(x: 0, y: 0, width: 220, height: 58))
        fields.addSubview(name)
        fields.addSubview(date)
        let alert = NSAlert()
        alert.messageText = "Whose birthday?"
        alert.informativeText = "The year does not matter."
        alert.accessoryView = fields
        alert.addButton(withTitle: "Add")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = name
        NSApp.activate(ignoringOtherApps: true)
        let who = { name.stringValue.trimmingCharacters(in: .whitespaces) }
        guard alert.runModal() == .alertFirstButtonReturn, !who().isEmpty else { return }
        let parts = Calendar(identifier: .gregorian).dateComponents([.month, .day], from: date.dateValue)
        birthdays.typed.append(Birthdays.Typed(name: who(), month: parts.month ?? 1, day: parts.day ?? 1))
        celebrate()
    }

    @objc func removeBirthday(_ item: NSMenuItem) {
        birthdays.typed.remove(at: item.tag)
        celebrate()
    }

    @objc func build() { town.progress.build() }
    @objc func buy(_ item: NSMenuItem) { town.progress.buy(Growth.extras[item.tag].0) }
    @objc func plant(_ item: NSMenuItem) { town.progress.plant(item.tag, day: TownView.now.day) }
    @objc func preview(_ item: NSMenuItem) { town.preview(age: item.tag) }
    @objc func previewScene(_ item: NSMenuItem) { town.preview(now: Moment.previews[item.tag].moment) }

    /// A camp looks much the same anywhere, so at least a finished town.
    @objc func previewPlace(_ item: NSMenuItem) { town.preview(age: town.progress.built < 12 ? 2 : nil, now: TownView.now, place: Place.allCases[item.tag]) }

    @objc func toggle(_ item: NSMenuItem) {
        if panel.isVisible { panel.orderOut(nil) } else { panel.orderFrontRegardless() }
        item.title = panel.isVisible ? "Hide Town" : "Show Town"
    }

    @objc func rescale(_ item: NSMenuItem) {
        UserDefaults.standard.set(townScales[item.tag], forKey: "townScale")
        place()
    }

    func nudge(by amount: Double) {
        let key = "dockNudge"
        UserDefaults.standard.set(UserDefaults.standard.double(forKey: key) + amount, forKey: key)
        place()
    }

    // The Dock is centred, so a wider guess starts further left.
    @objc func moveLeft() { nudge(by: 20) }
    @objc func moveRight() { nudge(by: -20) }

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
        if item.action == #selector(rescale) {
            let scale = townScales[item.tag]
            item.state = scale == min(UserDefaults.standard.double(forKey: "townScale"), largest) ? .on : .off
            return scale <= largest
        }
        return true
    }
}

func selfTest() {
    // Real Docks: tile size, icons and separators, macOS 26 or not, then the width and top edge they had on a 1920 screen.
    for (tile, units, glass, width, top) in [(64, 21.45, true, 1474, 89), (48, 21.45, true, 1132, 73), (36, 21.45, true, 822, 55), (128, 21.45, true, 1784, 103),
                                             (64, 19.45, false, 1328, 84), (42, 19.45, false, 862, 58), (128, 19.45, false, 1758, 106), (42, 20.9, false, 926, 58)] as [(CGFloat, CGFloat, Bool, CGFloat, CGFloat)] {
        precondition(abs(dockWidth(units: units, tile: tile, screen: 1920, glass: glass) - width) <= 3)
        precondition(abs(dockTop(pitch: dockPitch(units: units, tile: tile, screen: 1920), glass: glass) - top) <= 1)
    }
    precondition(largestScale(dockWidth: 640) == 2 && largestScale(dockWidth: 639) == 1.5 && largestScale(dockWidth: 200) == 0.5)
    Town.check()
    precondition(Birthdays.isBirthday("Sam's 30th Birthday") && Birthdays.isBirthday("BDAY dinner") && !Birthdays.isBirthday("Dentist"))
    precondition(southern("Australia/Brisbane") && southern("America/Sao_Paulo") && !southern("America/New_York") && !southern("Europe/London"))
    func revealed(_ was: Bool, _ x: CGFloat, _ y: CGFloat) -> Bool {
        dockRevealed(was: was, mouse: NSPoint(x: x, y: y), screen: NSRect(x: 0, y: 0, width: 1440, height: 900), top: 70)
    }
    precondition(revealed(false, 700, 0) && !revealed(false, 700, 40) && revealed(true, 700, 40) && !revealed(true, 700, 90) && !revealed(false, 1500, 0))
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
