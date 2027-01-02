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

    /// Called with what to say and where, in this view's points.
    var said: (Town.Reply, NSRect) -> Void = { _, _ in }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    /// The art pixel under a point in this view, whose rows count from the top.
    private func pixel(_ point: NSPoint) -> (x: Int, y: Int) {
        let scale = bounds.width / CGFloat(Town.width)
        return (Int((point.x / scale).rounded(.down)), townHeight - 1 - Int((point.y / scale).rounded(.down)))
    }

    func hasTarget(at point: NSPoint) -> Bool {
        guard bounds.contains(point) else { return false }
        let (x, y) = pixel(point)
        return (preview?.town ?? town).target(x: x, y: y) != nil
    }

    override func mouseDown(with event: NSEvent) {
        let point = convert(event.locationInWindow, from: nil), (x, y) = pixel(point)
        guard let target = (preview?.town ?? town).target(x: x, y: y) else { return }
        var reply: Town.Reply
        if preview != nil {
            reply = preview!.town.tap(target)
        } else {
            reply = town.tap(target)
            if case .visitor(let visitor) = target, progress.photograph(visitor, day: TownView.now.day) { reply.text += " Added to your album." }
        }
        said(reply, NSRect(x: point.x - 1, y: point.y, width: 2, height: 2))
    }

    /// Hours since the first day, by the Mac's clock, as the diary counts them.
    static var hour: Int { now.day * 24 + Int(now.hour) }

    static func date(ofHour hour: Int) -> Date {
        let calendar = Calendar(identifier: .gregorian), today = calendar.startOfDay(for: Date())
        let day = calendar.date(byAdding: .day, value: hour / 24 - now.day, to: today) ?? today
        return calendar.date(bySettingHour: hour % 24, minute: 0, second: 0, of: day) ?? day
    }

    func writeDiary() {
        progress.catchUp(to: TownView.hour) { hour in
            let date = TownView.date(ofHour: hour)
            var moment = TownView.moment(at: date)
            moment.occasions = Occasion.on(date, zone: .autoupdatingCurrent)
            return moment
        }
    }

    static var now: Moment { moment(at: Date()) }

    static func moment(at date: Date) -> Moment {
        let calendar = Calendar(identifier: .gregorian)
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

final class App: NSObject, NSApplicationDelegate, NSMenuItemValidation, NSMenuDelegate, NSSharingServicePickerDelegate, NSSharingServiceDelegate {
    let dock = Dock()
    var panel: NSPanel!
    var town: TownView!
    var statusItem: NSStatusItem!
    var staged: (version: String, app: URL)?
    var checking = false
    var updateItem: NSMenuItem!
    let ageItem = NSMenuItem(), coinItem = NSMenuItem(), todayItem = NSMenuItem(), buildMenu = NSMenu(), birthdayMenu = NSMenu(), diaryMenu = NSMenu(), albumMenu = NSMenu()
    let albumItem = NSMenuItem()
    let birthdays = Birthdays()
    var dockShows = true, target = NSRect.zero, slides = Date.distantPast
    var largest = 1.0
    let card = NSPopover()
    var cardCloses: DispatchWorkItem?
    var leftAt: Int?, news: [String] = [] // the hour the screen went dark, and what to tell once somebody is back
    var picker: NSSharingServicePicker?, outgoing: Postcard?
    var arrivals: [URL] = [] // opened before the town was ready
    var letters: [Postcard] = [] // arrived with a note nobody has been shown yet
    var checkingMail = false

    func applicationDidFinishLaunching(_ note: Notification) {
        UserDefaults.standard.register(defaults: ["automaticUpdates": true, "townScale": 1])
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar // above the Dock
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        panel.hidesOnDeactivate = false
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.ignoresMouseEvents = true // but see `feel`
        town = TownView()
        town.said = { [weak self] reply, place in self?.show(reply.title, reply.text, at: place) }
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
        menu.addItem(withTitle: "Town Diary", action: nil, keyEquivalent: "").submenu = diaryMenu
        menu.addItem(withTitle: "Show What I Missed", action: #selector(toggleNews), keyEquivalent: "").target = self
        albumItem.submenu = albumMenu
        menu.addItem(albumItem)
        menu.addItem(withTitle: "Send a Traveller…", action: #selector(sendTraveller), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Name the Couple…", action: #selector(nameCouple), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Link Two Towns…", action: #selector(linkTowns), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Birthdays and Events", action: nil, keyEquivalent: "").submenu = birthdayMenu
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
            self?.town.writeDiary()
            self?.town.progress.minute()
            self?.celebrate()
            self?.checkMail()
        }
        checkMail()
        if birthdays.usesCalendar { birthdays.ask() }
        if town.progress.written > 0 { leftAt = town.progress.written }
        welcomeBack()
        celebrate()
        let workspace = NSWorkspace.shared.notificationCenter
        workspace.addObserver(forName: NSWorkspace.screensDidSleepNotification, object: nil, queue: .main) { [weak self] _ in self?.leftAt = TownView.hour }
        workspace.addObserver(forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main) { [weak self] _ in self?.welcomeBack() }
        Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.place()
            self?.feel()
        }
        Timer.scheduledTimer(withTimeInterval: 1 / Double(Town.framesPerSecond), repeats: true) { [weak self] _ in
            // Rests while hidden, covered or on a sleeping screen.
            guard let self, self.panel.occlusionState.contains(.visible) else { return }
            self.town.advance()
        }
        arrivals.forEach(receive)
        arrivals = []
    }

    /// Takes clicks only while the pointer is on somebody, so the rest still reach whatever is behind the town.
    func feel() {
        let mouse = panel.convertPoint(fromScreen: NSEvent.mouseLocation)
        panel.ignoresMouseEvents = !(panel.isVisible && town.hasTarget(at: town.convert(mouse, from: nil)))
        let waiting = !news.isEmpty || !letters.isEmpty
        let locked = waiting && (CGSessionCopyCurrentDictionary() as? [String: Any])?["CGSSessionScreenIsLocked"] as? Bool ?? false
        if !news.isEmpty && !locked && panel.isVisible {
            show("While you were away", news.joined(separator: "\n"), at: NSRect(x: town.bounds.midX - 1, y: town.bounds.midY, width: 2, height: 2), seconds: 15)
            news = []
        } else if let letter = letters.first, leftAt == nil, !locked, panel.isVisible, !card.isShown {
            show("\(letter.name) brought a note from \(letter.town)", "“\(letter.note ?? "")”", at: NSRect(x: town.bounds.midX - 1, y: town.bounds.midY, width: 2, height: 2), seconds: 15)
            letters.removeFirst()
        }
    }

    /// Writes up the diary for the time nobody was looking, and tells the last of it.
    func welcomeBack() {
        town.writeDiary()
        if UserDefaults.standard.bool(forKey: "tellsNews"), let leftAt, TownView.hour > leftAt { news = town.progress.diary.filter { $0.hour > leftAt }.suffix(3).map(\.text) }
        leftAt = nil
    }

    func show(_ title: String, _ text: String, at place: NSRect, seconds: Double = 5) {
        let words = NSMutableAttributedString(string: title + "\n", attributes: [.font: NSFont.boldSystemFont(ofSize: 13), .foregroundColor: NSColor.labelColor])
        words.append(NSAttributedString(string: text, attributes: [.font: NSFont.systemFont(ofSize: 12), .foregroundColor: NSColor.labelColor]))
        let label = NSTextField(wrappingLabelWithString: "")
        label.attributedStringValue = words
        label.preferredMaxLayoutWidth = 260
        let size = label.sizeThatFits(NSSize(width: 260, height: 400))
        label.frame = NSRect(x: 14, y: 10, width: ceil(size.width), height: ceil(size.height))
        let content = NSViewController()
        content.view = NSView(frame: NSRect(x: 0, y: 0, width: label.frame.width + 28, height: label.frame.height + 20))
        content.view.addSubview(label)
        card.behavior = .applicationDefined
        card.contentViewController = content
        card.contentSize = content.view.frame.size
        card.show(relativeTo: place, of: town, preferredEdge: .maxY)
        cardCloses?.cancel()
        let close = DispatchWorkItem { [weak self] in self?.card.performClose(nil) }
        cardCloses = close
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: close)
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
        for plan in birthdays.plans {
            town.occasions.insert(plan.party ? .party : .banner(plan.color))
            town.progress.noteOncePerDay(plan.party ? "Everyone dressed up for \(plan.title)." : "Put a banner up for \(plan.title).")
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        let p = town.progress
        ageItem.title = p.next.map { "\(p.ageName) (\($0.name) in \($0.hours == 1 ? "1 hour" : "\($0.hours) hours"))" } ?? p.ageName
        coinItem.title = p.coins == 1 ? "1 coin" : "\(p.coins) coins"
        let today = birthdays.today + birthdays.plans.map(\.title)
        todayItem.title = "Today: " + today.joined(separator: ", ")
        todayItem.isHidden = today.isEmpty

        diaryMenu.removeAllItems()
        let time = DateFormatter()
        time.setLocalizedDateFormatFromTemplate("EEE j")
        for entry in p.diary.suffix(20).reversed() { diaryMenu.addItem(withTitle: "\(time.string(from: TownView.date(ofHour: entry.hour)))  \(entry.text)", action: nil, keyEquivalent: "") }

        albumItem.title = "Album (\(p.album.count) of \(Visitor.allCases.count))"
        albumMenu.removeAllItems()
        let day = DateFormatter()
        day.setLocalizedDateFormatFromTemplate("dMMMy")
        for visitor in Visitor.allCases {
            let caught = p.album[visitor.rawValue]
            let item = albumMenu.addItem(withTitle: caught.map { "\(visitor.name), \(day.string(from: TownView.date(ofHour: $0 * 24 + 12)))" } ?? "Not spotted yet. \(visitor.hint).", action: nil, keyEquivalent: "")
            if caught != nil { item.image = picture(of: visitor) }
        }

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
        if let price = p.buildingPrice { offer("Put Up the Next Building", price, #selector(build)) }
        for (i, extra) in Growth.extras.enumerated() where !p.extras.contains(extra.0) { offer(extra.0, extra.1, #selector(buy), tag: i) }
        if p.garden.count < Growth.gardenSize {
            buildMenu.addItem(.separator())
            for (i, flower) in Growth.flowers.enumerated() { offer("Plant a \(flower.0)", Growth.flowerPrice, #selector(plant), tag: i) }
        }
        if buildMenu.items.isEmpty { buildMenu.addItem(withTitle: "Nothing left to build right now", action: nil, keyEquivalent: "").isEnabled = false }
    }

    @objc func toggleCalendar() {
        if birthdays.usesCalendar && birthdays.allowed {
            birthdays.usesCalendar = false
        } else {
            birthdays.usesCalendar = true
            if EKEventStore.authorizationStatus(for: .event) == .notDetermined {
                birthdays.ask()
            } else if !birthdays.allowed {
                say("Docktown can't see your calendar", "Turn it on in System Settings > Privacy & Security > Calendars and pick full access. You can also just add birthdays yourself.")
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
        alert.informativeText = "Don't worry about the year."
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

    func picture(of visitor: Visitor) -> NSImage? {
        let (width, height, pixels) = visitor.picture
        guard let data = CGDataProvider(data: Data(pixels) as CFData), let image = CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: data, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return nil }
        return NSImage(size: NSSize(width: width * 2, height: height * 2), flipped: false) { rect in
            NSGraphicsContext.current?.cgContext.interpolationQuality = .none
            NSGraphicsContext.current?.cgContext.draw(image, in: rect)
            return true
        }
    }

    @objc func nameCouple() {
        let fields = [32.0, 0].map { NSTextField(frame: NSRect(x: 0, y: $0, width: 220, height: 24)) }, view = NSView(frame: NSRect(x: 0, y: 0, width: 220, height: 56))
        for (i, field) in fields.enumerated() {
            field.stringValue = town.progress.couple[i]
            field.placeholderString = Growth().name(i)
            view.addSubview(field)
        }
        let alert = NSAlert()
        alert.messageText = "What are their names?"
        alert.informativeText = "The top one is in blue and the bottom one is in pink."
        alert.accessoryView = view
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = fields[0]
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        town.progress.couple = fields.map { Postcard.tidy($0.stringValue) }
    }

    // MARK: Visiting

    /// A traveller goes as a small file, by AirDrop, Messages or Mail, and arrives when the other Docktown opens it.
    @objc func sendTraveller() {
        let who = town.progress.traveller
        let folder = Mail.folder
        let note = NSTextField(frame: NSRect(x: 0, y: 64, width: 220, height: 58))
        note.placeholderString = "Add a note (optional)"
        let from = NSTextField(frame: NSRect(x: 0, y: 32, width: 220, height: 24)), gift = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 220, height: 26))
        from.placeholderString = "Your town's name"
        from.stringValue = town.progress.town
        gift.addItems(withTitles: ["\(Postcard.coins) coins"] + Growth.flowers.map { "A \($0.0.lowercased()) to plant" })
        let view = NSView(frame: NSRect(x: 0, y: 0, width: 220, height: 122))
        view.addSubview(note)
        view.addSubview(from)
        view.addSubview(gift)
        let alert = NSAlert()
        alert.messageText = "\(who) wants to visit another town"
        alert.informativeText = (folder == nil ? "Send \(who) to someone else who has Docktown. Once they open the file, \(who)" : "\(who) heads to the town you're linked with and") + " wanders around their town until tomorrow. The present costs \(Postcard.coins) coins."
        alert.accessoryView = view
        alert.addButton(withTitle: folder == nil ? "Send…" : "Send")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = note
        NSApp.activate(ignoringOtherApps: true)
        guard alert.runModal() == .alertFirstButtonReturn, let button = statusItem.button else { return }
        let name = Postcard.tidy(from.stringValue)
        town.progress.town = name
        let postcard = Postcard(name: who, town: name, flower: gift.indexOfSelectedItem == 0 ? nil : gift.indexOfSelectedItem - 1, note: note.stringValue)
        if let folder {
            do { try Mail.send(postcard, to: folder) } catch { return say("\(who) couldn't leave", error.localizedDescription) }
            return town.progress.sent(postcard)
        }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(who) is visiting").appendingPathExtension(Postcard.fileExtension)
        do { try JSONEncoder().encode(postcard).write(to: file) } catch { return say("\(who) couldn't leave", error.localizedDescription) }
        outgoing = postcard
        let picker = NSSharingServicePicker(items: [file])
        picker.delegate = self
        self.picker = picker
        picker.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
    }

    func sharingServicePicker(_ picker: NSSharingServicePicker, delegateFor service: NSSharingService) -> NSSharingServiceDelegate? { self }

    func sharingService(_ service: NSSharingService, didShareItems items: [Any]) {
        if let outgoing { town.progress.sent(outgoing) }
        outgoing = nil
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        if town == nil { arrivals += urls } else { urls.forEach(receive) }
    }

    func receive(_ url: URL) {
        guard let postcard = Mail.read(url) else { return say("Couldn't open that file", "Docktown wasn't able to read it.") }
        town.writeDiary()
        guard let gift = town.progress.welcome(postcard, day: TownView.now.day) else { return say("\(postcard.name) has already visited", "Each traveller only works once.") }
        say("\(postcard.name) is here from \(postcard.town)", "They brought \(gift) and they're staying until tomorrow." + (postcard.note.map { "\n\n“\($0)”" } ?? ""))
    }

    /// Two Docktowns that share a folder, usually in iCloud Drive, leave their travellers in it for each other.
    @objc func linkTowns() {
        let name = NSTextField(frame: NSRect(x: 0, y: 0, width: 220, height: 24)), linked = Mail.folder
        name.placeholderString = "Your town's name"
        name.stringValue = town.progress.town
        let alert = NSAlert()
        alert.messageText = linked == nil ? "Link your town with someone else's" : "Linked using “\(linked!.lastPathComponent)”"
        alert.informativeText = linked == nil
            ? "Once a day, someone from your town walks over to theirs. Any travellers and notes you send go straight there too.\n\nTo set it up, make a folder in iCloud Drive and share it with the other person from Finder. Make sure they're allowed to edit it. Then both of you choose that folder here."
            : Mail.reachable ? "Someone walks over to the other town once a day." : "Docktown can't open that folder right now. If you've moved it, choose it again."
        alert.accessoryView = name
        alert.addButton(withTitle: "Choose Folder…")
        alert.addButton(withTitle: linked == nil ? "Cancel" : "Done")
        if linked != nil { alert.addButton(withTitle: "Stop Visits") }
        NSApp.activate(ignoringOtherApps: true)
        let answer = alert.runModal()
        if linked != nil || answer == .alertFirstButtonReturn { town.progress.town = Postcard.tidy(name.stringValue) }
        if answer == .alertThirdButtonReturn { Mail.folder = nil }
        guard answer == .alertFirstButtonReturn else { return }
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.canCreateDirectories = true
        panel.prompt = "Link"
        panel.message = "Choose the folder you both share."
        panel.directoryURL = linked ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Mobile Documents/com~apple~CloudDocs")
        guard panel.runModal() == .OK, let folder = panel.url else { return }
        Mail.folder = folder
        checkMail()
    }

    /// Lets in whoever is waiting in the shared folder, and sends somebody over once a day.
    func checkMail() {
        guard !checkingMail, let folder = Mail.folder else { return }
        checkingMail = true
        let known = Set(town.progress.postcards)
        DispatchQueue.global(qos: .utility).async { // a file may still have to come down from iCloud
            let found = Mail.look(in: folder, known: known)
            DispatchQueue.main.async { [self] in
                checkingMail = false
                Mail.reachable = found != nil
                guard let found, Mail.folder == folder else { return }
                town.writeDiary()
                for (url, postcard) in found.arrived where town.progress.welcome(postcard, day: TownView.now.day) != nil {
                    if postcard.note != nil { letters.append(postcard) }
                    try? FileManager.default.removeItem(at: url)
                }
                let now = TownView.now
                guard now.hour >= 9, now.hour < 18, Mail.lastTrip != now.day, !found.names.contains(Mail.lastFile) else { return }
                let postcard = Postcard(name: town.progress.traveller, town: town.progress.town)
                guard (try? Mail.send(postcard, to: folder)) != nil else { return }
                town.progress.sent(postcard, price: 0)
            }
        }
    }

    @objc func removeBirthday(_ item: NSMenuItem) {
        birthdays.typed.remove(at: item.tag)
        celebrate()
    }

    @objc func build() { town.progress.build() }
    @objc func buy(_ item: NSMenuItem) { town.progress.buy(Growth.extras[item.tag].0) }
    @objc func plant(_ item: NSMenuItem) { town.progress.plant(item.tag, day: TownView.now.day) }
    @objc func preview(_ item: NSMenuItem) { town.preview(age: item.tag) }
    @objc func previewScene(_ item: NSMenuItem) {
        var now = Moment.previews[item.tag].moment
        if now.visitor != nil { // a different one each time
            now.visitor = Visitor.allCases.randomElement()
            if now.visitor == .ufo { now.hour = 20 }
        }
        town.preview(age: now.visitor == .whale ? 3 : nil, now: now)
    }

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

    /// Off until somebody asks for it; the diary is written either way.
    @objc func toggleNews() {
        let key = "tellsNews"
        UserDefaults.standard.set(!UserDefaults.standard.bool(forKey: key), forKey: key)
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
            say("Couldn't install the update", error.localizedDescription)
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
                    if tellMe { say("Docktown \(found.version) is ready", "Choose Restart to Update in the menu to install it.") }
                } else if tellMe {
                    say("You're up to date", "Docktown \(Update.current) is the latest version.")
                }
            } catch {
                if tellMe { say("Couldn't update", error.localizedDescription) }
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
        if item.action == #selector(toggleNews) { item.state = UserDefaults.standard.bool(forKey: "tellsNews") ? .on : .off }
        if item.action == #selector(linkTowns) { item.state = Mail.folder == nil ? .off : Mail.reachable ? .on : .mixed }
        if item.action == #selector(rescale) {
            let scale = townScales[item.tag]
            item.state = scale == min(UserDefaults.standard.double(forKey: "townScale"), largest) ? .on : .off
            return scale <= largest
        }
        if item.action == #selector(sendTraveller) { return town.progress.coins >= Postcard.coins }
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
    Mail.check()
    precondition(Birthdays.isBirthday("Sam's 30th Birthday") && Birthdays.isBirthday("BDAY dinner") && !Birthdays.isBirthday("Dentist"))
    precondition(Birthdays.isParty("Dan & Jo's Wedding") && Birthdays.isParty("Office party!") && !Birthdays.isParty("Third-party review") && !Birthdays.isParty("Partying shot"))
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
