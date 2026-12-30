/// The town and everyone in it, living by the Mac's clock.
/// Set `progress`, call `step` for every frame and `pixels` to see it.
public struct Town {
    public static let framesPerSecond = 8
    public static let width = 300
    public var progress: Growth

    enum Doing { case walking, idle, sitting, asleep }

    struct Villager {
        var x: Int, target: Int
        var face = 1, wait = 0, heart = 0
        var doing = Doing.idle
    }

    struct Kitten {
        var x: Int, target: Int
        var face = 1, wait = 0
    }

    var people: [Villager] = []
    var cat = (x: 0, up: 0, face: 1, moving: false, napping: false)
    var kittens: [Kitten] = []
    var beat = 0
    var now: Moment
    private var hour: Double { now.hour }
    private var day: Int { now.day }
    private var dice: Dice
    private var shown: Int // plots rebuilt so far, as drawn
    private var works = 0 // frames left on the newest building's scaffolding
    // Frames left of whatever a click started.
    var fled = 0, petted: (x: Int, y: Int, left: Int)?, thrown: (x: Int, left: Int, snow: Bool)?

    private let width = Town.width, middle = 108 // the fire, later the barbecue

    public init(progress: Growth, now: Moment, seed: UInt64 = 1) {
        self.progress = progress
        self.now = now
        shown = progress.built
        dice = Dice(state: seed)
        // Let them live a couple of minutes unseen, so the town is already busy when it appears.
        for _ in 0..<1200 { step(now) }
        works = 0
    }

    // MARK: Growing

    /// The order plots are rebuilt in, the same in every age.
    static let order = [2, 4, 0, 5, 3, 1]

    func age(ofPlot plot: Int) -> Int {
        let place = Town.order.firstIndex(of: plot)!
        return shown / Growth.plots + (place < shown % Growth.plots ? 1 : 0)
    }

    /// The age people dress for: it turns halfway through the building work.
    var era: Int { (shown + Growth.plots / 2) / Growth.plots }

    // MARK: Who is who

    static let headcount = [7, 10, 16, 20]
    private func isKid(_ i: Int) -> Bool { [4, 9, 15].contains(i) }

    private func look(_ i: Int) -> Look {
        // The couple come first and always go together. His blue and her pink stay with them through the ages.
        // shortcut: placeholder looks, change them here once Mitch says what the two of them look like
        if i == 0 { return Look(wear: hex(0x4D7792), skin: hex(0xE8B48C), hair: ink) }
        if i == 1 { return Look(wear: hex(0xE8607A), skin: hex(0xE8B48C), hair: hex(0x6B4030), long: true, flower: true) }
        if isKid(i) && now.occasions.contains(.halloween) { return Look(wear: hex(0xF4F1E4), skin: hex(0xF4F1E4), hair: hex(0xF9F4F3), kid: true) }
        let skins = [0x8A5A3C, 0xC98C61, 0x8A5A3C, 0x5E3A28, 0xE8B48C], hairs = [0x33283F, 0x5B393F, 0x33283F, 0x33283F, 0xDBD2D0]
        let furs = [0xA8683C, 0xB98A5E, 0xA8683C, 0x7A5236, 0xB98A5E]
        let clothes = [0xD9482F, 0xF0B850, 0xF4F1E4, 0x7D9A5A, 0xCF8F78, 0x7CC7C4, 0x9A2C34]
        let n = (i - 2) % 5
        return Look(wear: hex(era == 0 ? furs[n] : clothes[(i * 3) % 7]), skin: hex(skins[n]), hair: hex(hairs[(i - 2 + (i - 2) / 5) % 5]),
                    kid: isKid(i), long: n == 1, spear: i == 2 && era == 0)
    }

    private func home(_ i: Int) -> Int {
        [26, 58, 140, 170, 196, 264][Folk.plot(of: i)]
    }

    /// Some get up, and turn in, before others.
    private func early(_ i: Int) -> Double { i < 2 ? 0 : Double(i * 7 % 10) / 10 }

    /// Places round the fire. In the town and city only the couple sit, on their bench.
    private func seat(_ i: Int) -> Int? {
        let seats = [-18, -13, 6, 11, 16, -8, -25, -31, -36, -41]
        return i < (era < 2 ? seats.count : 2) ? middle + seats[i] : nil
    }

    // MARK: Living

    public mutating func step(_ now: Moment) {
        self.now = now
        beat += 1
        works = max(0, works - 1)
        fled = max(0, fled - 1)
        petted = petted.flatMap { $0.left > 1 ? ($0.x, $0.y, $0.left - 1) : nil }
        thrown = thrown.flatMap { $0.left > 1 ? ($0.x, $0.left - 1, $0.snow) : nil }
        if progress.built < shown || progress.built > shown + 1 {
            shown = progress.built // a preview, or a preview ending
            works = 0
        } else if progress.built > shown && works == 0 {
            shown += 1
            works = 20 * Town.framesPerSecond
        }
        let count = Town.headcount[era]
        if people.count > count { people.removeLast(people.count - count) }
        while people.count < count { // newcomers start from home
            people.append(Villager(x: home(people.count), target: home(people.count)))
        }

        for i in people.indices where i != 1 { move(i) }
        // She keeps pace beside him, hand in hand.
        people[1] = people[0]
        people[1].x += 5
        meet()
        moveCat()
        moveKittens()
    }

    private func inBed(_ i: Int) -> Bool {
        if feast && !now.occasions.isDisjoint(with: [.newYearsEve, .newYearsDay]) { return false } // up to see the new year in
        return hour >= 22.5 - early(i) || hour < 6.5 - early(i)
    }

    /// Someone minds the fire all night; later on, a few people are always about.
    private func isUpLate(_ i: Int) -> Bool { era < 2 ? i == 2 : i % 5 == 2 }

    private static let throwers = (4, 3)

    /// Where today's event wants someone, if it does.
    private func place(_ i: Int) -> (x: Int, face: Int, sits: Bool)? {
        if partying && !inBed(i) {
            let spots = [-18, -13, 20, 25, 30, -8, -25, -31, -36, 35]
            return i < spots.count ? (middle + spots[i], spots[i] < 10 ? 1 : -1, false) : nil
        }
        switch now.event {
        case .picnic: return i < 2 ? (middle + 12 + i * 5, 1, true) : nil
        case .stars: return i < 2 ? (241 + i * 5, 1, true) : nil
        case .fight: return i == Town.throwers.0 ? (161, 1, false) : i == Town.throwers.1 ? (182, -1, false) : nil
        default: return nil
        }
    }

    /// A birthday, or a party from the Mac's calendar.
    private var dressed: Bool { !now.occasions.isDisjoint(with: [.birthday, .party]) }

    /// Everyone gathers round the cake at lunch and again in the evening.
    private var partying: Bool { dressed && (hour >= 12 && hour < 14 || hour >= 17.5 && hour < 21) }

    private mutating func move(_ i: Int) {
        var p = people[i]
        defer { people[i] = p }
        p.heart = max(0, p.heart - 1)
        p.wait = max(0, p.wait - 1)
        // Rain sends most people indoors, but the two of them share an umbrella.
        let sleeps = !isUpLate(i) && (inBed(i) || (now.event == .rain && i > 1))
        let outing = sleeps ? nil : place(i)
        let goal = sleeps ? home(i) : outing?.x ?? (inBed(i) || hour >= 18 - early(i) ? seat(i) : nil)

        if let goal {
            p.target = goal
            p.wait = 0
        } else if p.doing == .asleep || p.doing == .sitting {
            p.doing = .idle
            p.wait = 0
        }
        if p.x != p.target && p.wait == 0 {
            p.doing = .walking
            p.face = p.target > p.x ? 1 : -1
            if isKid(i) || beat % 2 == 0 { p.x += p.face }
            return
        }
        if goal != nil {
            p.doing = sleeps ? .asleep : outing.map { $0.sits } ?? true ? .sitting : .idle
            p.face = outing.map { $0.face } ?? (p.x < middle ? 1 : -1)
            if i == 0 && p.doing == .sitting && p.heart == 0 && Int.random(in: 0..<400, using: &dice) == 0 { p.heart = 24 }
        } else if p.doing == .walking {
            p.doing = .idle
            p.wait = Int.random(in: 16...(isKid(i) ? 32 : 90), using: &dice)
            if i == 0 && Int.random(in: 0..<3, using: &dice) == 0 { p.heart = 24 }
        } else if p.wait == 0 {
            p.target = Int.random(in: 8...(width - 16), using: &dice)
        }
    }

    /// Two people who pass each other sometimes stop to say hello.
    private mutating func meet() {
        for a in people.indices.dropFirst(2) {
            for b in people.indices.dropFirst(a + 1) {
                guard people[a].doing == .walking, people[b].doing == .walking, abs(people[a].x - people[b].x) == 6,
                      people[a].face != people[b].face, (people[b].x > people[a].x) == (people[a].face > 0),
                      hour >= 7, hour < 17, Int.random(in: 0..<(era + 1), using: &dice) == 0 else { continue }
                for i in [a, b] {
                    people[i].doing = .idle
                    people[i].wait = 32
                }
                people[a].heart = 24
            }
        }
    }

    /// By day the cat naps on a different roof each day; at night it curls up in the middle of town.
    private mutating func moveCat() {
        let plot = day % 3
        let (x, up) = now.event == .rain ? (Canvas.plots[4].x + 20, 0) : hour >= 9 && hour < 17 ? Canvas.perches[plot][age(ofPlot: [0, 4, 5][plot])] : (middle + 21, 0)
        cat.napping = false
        cat.moving = cat.x != x || cat.up != up
        if cat.x != x {
            if cat.up > 0 { cat.up -= 1; return } // climb down first
            cat.face = x > cat.x ? 1 : -1
            if beat % 2 == 0 { cat.x += cat.face }
        } else if cat.up != up {
            cat.up += up > cat.up ? 1 : -1
        } else {
            cat.napping = !(hour >= 17 && hour < 21) && hour >= 1 // sits up while people are about in the evening
            cat.face = up == 0 && x > middle ? -1 : 1
        }
    }

    private var kittensSleep: Bool { hour >= 20 || hour < 7 }

    private mutating func moveKittens() {
        guard era > 0 else { return kittens = [] }
        if kittens.isEmpty { kittens = (0..<3).map { Kitten(x: 60 + $0 * 70, target: 60 + $0 * 70) } }
        for i in kittens.indices {
            var k = kittens[i]
            k.wait = max(0, k.wait - 1)
            if kittensSleep { k.target = middle + [-46, 14, 31][i]; k.wait = 0 }
            if k.x != k.target && k.wait == 0 {
                k.face = k.target > k.x ? 1 : -1
                if beat % 4 != 0 { k.x += k.face }
                if k.x == k.target { k.wait = Int.random(in: 20...80, using: &dice) }
            } else if k.wait == 0 && !kittensSleep {
                k.target = min(width - 14, max(8, k.x + Int.random(in: -50...50, using: &dice)))
            }
            kittens[i] = k
        }
    }

    // MARK: Drawing

    /// 0 in daylight, 1 at night.
    static func night(_ hour: Double) -> Double {
        hour < 12 ? min(1, max(0, (6.5 - hour) / 1.5)) : min(1, max(0, (hour - 17.5) / 1.5))
    }

    /// `width` x `townHeight` pixels of premultiplied RGBA, top row first.
    public func pixels() -> [UInt8] {
        let night = Town.night(hour), cosy = hour >= 17 || hour < 6.5
        let on = night == 0 ? 0 : hour >= 17 && hour < 23 ? 0.85 : era == 3 ? 0.35 : 0.12 // lit windows
        let ages = (0..<Growth.plots).map(age(ofPlot:))
        var c = Canvas(width: width, now: now)
        c.street(beat: beat) { x in era == 3 ? 3 : min(2, Canvas.plots.firstIndex { x >= $0.x - 10 && x < $0.x + $0.w + 8 }.map { ages[$0] } ?? era) } // the river comes all at once
        for (plot, age) in ages.enumerated() { c.behind(plot, age: age, on: on) }
        c.tree(227, size: 5)
        for (plot, age) in ages.enumerated() { c.plot(plot, age: age, on: on, hour: hour, beat: beat) }
        c.settle(now.snow)
        if now.occasions.contains(.christmas) { c.fairyLights(beat: beat) }
        c.fallenLeaves(now.season < 1 ? now.blossom : now.turned * (1 - now.snow) * (now.season < 3 ? 1 : 0.5), beat: beat)
        if now.snow > 0.7 { c.snowman(223) }
        if works > 0 {
            let site = Canvas.plots[Town.order[(shown - 1) % Growth.plots]]
            c.scaffold(site.x, site.w, beat: beat)
        }
        if era == 0 && now.snow == 0 {
            for (x, color) in [(56, 0xF0B850), (90, 0xF4F1E4), (157, 0xE8607A), (186, 0xF0B850), (274, 0xF0B850)] { c.flower(x, color) }
        }
        drawGarden(&c)
        if now.event == .lanterns { c.lanterns(84, 131, beat: beat) } else if let colors = flags { c.bunting(84, 131, colors) } else if progress.extras.contains("Bunting") { c.bunting(84, 131) }
        if progress.extras.contains("Lamp Posts") { for x in [49, 85, 131, 187, 255] { c.lampPost(x, on: cosy) } }
        if progress.extras.contains("Bench") || era >= 2 { c.bench(middle - 20) }
        if era >= 2 { c.bin(80); c.stall(middle + 4, lit: cosy || hour >= 11 && hour < 14, beat: beat) } else { c.smoke(middle + 1, ground - (cosy ? 9 : 4), beat: beat) }

        dressUp(&c)
        if now.event == .picnic { c.picnic(middle + 9) }
        if let visitor { c.visitor(visitor, beat: beat) }
        drawPlay(&c)
        if now.event == .stars { c.telescope(251) }
        for (i, p) in people.enumerated().reversed() where p.doing != .asleep {
            let dancing = partying && p.doing == .idle && (beat / 3 + i) % 2 == 0
            let pose: Pose = p.doing == .sitting ? .sit : p.doing == .walking && beat % 4 < 2 || dancing ? .stride : .stand
            c.person(p.x, look(i), face: p.face, pose: pose)
            if let hat = hat(i) { c.hat(p.x, ground - (isKid(i) ? 5 : 7) + (pose == .sit && !isKid(i) ? 1 : 0), hat, face: p.face) }
            if i == 0 { // holding hands
                c.dot(p.x + 3, ground - 3, look(0).skin)
                if p.face < 0 { c.dot(p.x + 4, ground - 3, look(0).skin) }
            }
        }
        for (i, k) in kittens.enumerated() {
            let running = k.wait == 0 && k.x != k.target
            c.kitten(k.x, ground - 1 - (running && beat % 4 < 2 ? 1 : 0), [0xE0903C, 0x8F8A94, 0xF3D9B0][i], face: k.face, asleep: kittensSleep && !running, beat: beat)
            if i == 0 && running && !kittensSleep && now.snow == 0 && now.event != .rain { c.butterfly(k.x + (k.face > 0 ? 8 : -5), ground - 8 - beat / 3 % 3, beat: beat) }
        }
        c.cat(cat.x, ground - 1 - cat.up, cat.moving ? .walk : cat.napping ? .nap : .sit, face: cat.face, beat: beat)
        if era == 3 {
            for i in 0..<2 { c.ride((beat / 2 + i * 260) % 520 - 27, beat: beat) }
        }
        if now.event == .rain && people[0].doing != .asleep { c.umbrella(people[0].x) }
        let (a, b) = (people[Town.throwers.0], people[Town.throwers.1])
        if now.event == .fight && a.x == 161 && b.x == 182 { c.volley(a.x + 4, b.x - 2, snow: now.snow > 0, beat: beat) }
        if now.event == .rain || now.event == .snowfall { c.falling(snow: now.event == .snowfall, beat: beat) }
        if dressed && !cat.moving { c.hat(cat.x + (cat.napping ? (cat.face > 0 ? 6 : 1) : cat.face > 0 ? 2 : 0), ground - 5 - cat.up + (cat.napping ? 0 : -1), .party(0x7CC7C4), face: 1) }
        c.grade(night: night, hearths: [(middle, era < 2 ? 60 : 110)] + (now.event == .stars ? [(246, 40)] : []))
        if era < 2 { c.fire(middle, size: feast ? 2 : cosy ? 1 : 0, beat: beat) }
        if era >= 2 && feast { c.fireworks(beat: beat, every: hour >= 23.8 || hour < 0.3 ? 5 : 12) }
        // Flying foxes set out at dusk, whatever the day.
        if now.occasions.contains(.halloween) && cosy || hour >= 17.8 && hour < 18.8 && now.place == .australia && now.snow == 0 && now.event != .rain { c.bats(beat: beat) }
        if dressed { c.confetti(80, 136, beat: beat) }
        if now.event == .stars { c.stars(beat: beat) }
        if now.event == .lanterns { c.fireflies(beat: beat) }
        for (i, p) in people.enumerated() where p.heart > 0 && i != 1 && p.doing != .asleep {
            c.heart(p.x + (i == 0 ? 2 : 3), ground - 11 - (24 - p.heart) / 8, big: i == 0)
        }

        drawThrow(&c)

        let low = 1 - abs(night * 2 - 1) // sunrise and sunset
        let sky = mix(mix(hex(0x9CC7DC), hex(0x202F5B), night), hex(0xF0A070), low * 0.8)
        return c.pixels(tint: sky, strength: 0.2 + 0.14 * night)
    }

    /// An evening for fireworks, or a bonfire before there is a town to let them off in.
    private var feast: Bool {
        now.occasions.contains { occasion in
            switch occasion {
            case .newYearsEve: return hour >= 18.5
            case .newYearsDay: return hour < 1
            case .national: return hour >= 18.5 && hour < 22
            default: return false
            }
        }
    }

    private var flags: [Int]? {
        for case .national(let colors) in now.occasions { return colors }
        if !now.occasions.isDisjoint(with: [.birthday, .party, .newYearsEve]) { return [0xE8607A, 0xF0B850, 0x7CC7C4, 0xF4F1E4] }
        for case .banner(let color) in now.occasions { return [color, 0xF4F1E4] }
        return nil
    }

    private func hat(_ i: Int) -> Canvas.Hat? {
        if dressed { return .party([0xF0B850, 0x7CC7C4, 0xE8607A][i % 3]) }
        if now.occasions.contains(.christmas) && i % 3 == 0 { return .santa }
        if now.occasions.contains(.halloween) && i % 3 == 1 { return .witch }
        return nil
    }

    private func dressUp(_ c: inout Canvas) {
        if dressed {
            c.balloons(86, beat: beat)
            c.balloons(130, beat: beat + 4)
            if now.occasions.contains(.birthday) { c.cake(middle + 11, beat: beat) }
        }
        if now.occasions.contains(.christmas) {
            c.christmasTree(middle + 20, beat: beat, presents: true)
            if now.season >= 0.7 && now.season < 2.2 { c.beach(219) }
        }
        if now.occasions.contains(.halloween) { for x in [48, 92, 152, 186, 224, 256, 288] { c.pumpkin(x) } }
        if now.occasions.contains(.easter) {
            for i in 0..<14 where Double(i) > hour - 9 { c.egg(18 + i * 53 % 264, i) } // found one by one through the day
            let walk = beat / 2 % 480
            c.bunny(20 + (walk < 240 ? walk : 480 - walk), face: walk < 240 ? 1 : -1, beat: beat)
        }
        if now.occasions.contains(.lunarNewYear) {
            c.redLanterns()
            let walk = beat / 2 % 400
            if hour >= 9 && hour < 22 { c.dragon(30 + (walk < 200 ? walk : 400 - walk), face: walk < 200 ? 1 : -1, beat: beat) }
        }
    }

    private func drawGarden(_ c: inout Canvas) {
        guard !progress.garden.isEmpty else { return }
        for i in 0..<25 { c.dot(230 + i, ground, i % 3 == 0 ? hex(0x78605B) : wood) }
        for x in [229, 255] { c.dot(x, ground - 1, hex(0xF4F1E4)); c.dot(x, ground - 2, hex(0xF4F1E4)) }
        for (i, f) in progress.garden.enumerated() {
            c.planted(232 + i * 3, Growth.flowers[f.kind].1, days: max(0, day - f.planted))
        }
    }

    // MARK: Checking

    /// Lives through two days in every age and stops the program if anything goes wrong.
    public static func check() {
        Growth.check()
        Moment.check()
        Place.check()
        Occasion.check()
        Visitor.check()
        Growth.checkDiary()
        checkPlay()
        func at(_ hour: Double, _ day: Int = 0) -> Moment { Moment(hour: hour, day: day, season: 1.5, event: nil) }
        precondition(night(12) == 0 && night(0) == 1 && night(23) == 1 && night(6.5) == 0)
        for age in 0..<4 {
            var town = Town(progress: Growth().imagining(age: age), now: at(12))
            precondition(town.people.count == headcount[age] && town.kittens.count == (age > 0 ? 3 : 0))
            var travelled = 0
            for frame in 0..<48_000 {
                let hour = Double(frame) / 1000, before = town.people[0].x
                town.step(at(hour.truncatingRemainder(dividingBy: 24), Int(hour / 24)))
                travelled += abs(town.people[0].x - before)
                precondition(town.people.allSatisfy { $0.x >= 4 && $0.x + 4 < width }, "someone left the town")
                precondition(town.cat.x >= 0 && town.cat.x + 10 < width && town.cat.up >= 0, "the cat left the town")
                precondition(town.people[1].x == town.people[0].x + 5, "the couple were parted")
                let asleep = town.people.filter { $0.doing == .asleep }.count
                switch frame % 24_000 {
                case 3_000: precondition(asleep == town.people.count - town.people.indices.filter(town.isUpLate).count, "only a few are up at night")
                case 12_000: precondition(!town.people.contains { $0.doing == .asleep || $0.doing == .sitting }, "nobody idles by day")
                case 20_000: precondition(town.people.filter { $0.doing == .sitting }.count == [7, 10, 2, 2][age], "evenings are spent together")
                default: break
                }
                if frame % 1000 == 0 { precondition(town.pixels().count == width * townHeight * 4) }
            }
            precondition(travelled > 500, "nobody walks")
        }
        // Everyone gets to where an event wants them, in every age.
        for age in 0..<4 {
            for event in [Moment.Event.picnic, .stars, .fight, .rain, .snowfall, .lanterns] {
                let hour = event == .stars || event == .lanterns ? 20.0 : 13, now = Moment(hour: hour, day: 0, season: event == .snowfall ? 3.5 : 1.5, event: event)
                let town = Town(progress: Growth().imagining(age: age), now: now)
                precondition(town.people.indices.allSatisfy { i in town.place(i).map { $0.x == town.people[i].x } ?? true }, "someone missed the \(event)")
                precondition(town.people[0].doing != .asleep && !town.pixels().isEmpty)
            }
        }
        for age in 0..<4 {
            for scene in Moment.previews {
                let town = Town(progress: Growth().imagining(age: age), now: scene.moment)
                precondition(!town.pixels().isEmpty)
                if scene.moment.occasions == [.birthday] { precondition(town.partying && town.people[4].x == town.place(4)!.x, "someone missed the party") }
            }
        }
        for place in Place.allCases {
            for age in 0..<4 {
                for hour in [12.0, 20] {
                    var now = at(hour)
                    now.place = place
                    precondition(!Town(progress: Growth().imagining(age: age), now: now).pixels().isEmpty)
                }
            }
        }
        // A new building gets scaffolding for a while, and only one goes up at a time.
        var town = Town(progress: Growth(), now: at(12))
        town.progress.built = 1
        town.step(at(12))
        precondition(town.shown == 1 && town.works > 0 && town.age(ofPlot: 2) == 1 && town.age(ofPlot: 1) == 0)
        town.progress.built = 2
        for _ in 0..<200 { town.step(at(12)) }
        precondition(town.shown == 2 && town.works > 0)
    }
}
