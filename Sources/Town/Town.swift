/// The cave camp: seven people and a cat, living by the Mac's clock.
/// Call `step` for every frame and `pixels` to see it.
public struct Town {
    public static let framesPerSecond = 8
    public let width: Int

    private enum Doing { case walking, idle, sitting, asleep }

    private struct Villager {
        var look: Look
        var home: Int, seat: Int // where they sleep, and where they sit in the evening
        var early: Double // some get up, and turn in, before others
        var x: Int, target: Int
        var face = 1, wait = 0, heart = 0
        var doing = Doing.idle
    }

    private var people: [Villager] = []
    private var cat = (x: 0, up: 0, face: 1, moving: false, napping: false)
    private var beat = 0
    private var hour = 12.0, day = 0
    private var dice: Dice

    // Where things stand. Planned on a strip 300 wide and spread out to fit.
    private func spot(_ x: Int) -> Int { x * width / 300 }
    private var caveX: Int { spot(14) }
    private var fireX: Int { spot(108) }
    private var tents: [Int] { [spot(136), spot(196)] }
    private var rackX: Int { spot(212) }

    public init(width: Int, hour: Double, day: Int, seed: UInt64 = 1) {
        self.width = width
        self.hour = hour
        self.day = day
        dice = Dice(state: seed)
        let fur = hex(0xA8683C), hide = hex(0x7A5236), tan = hex(0xB98A5E)
        let skin = [0xE8B48C, 0xC98C61, 0x8A5A3C, 0x5E3A28].map(hex)
        let cave = caveX + 12, near = tents[0] + 4, far = tents[1] + 4
        func add(_ look: Look, _ home: Int, _ seat: Int, _ early: Double) {
            people.append(Villager(look: look, home: home, seat: fireX + seat, early: early, x: home, target: home))
        }
        // The couple come first and always go together. His blue and her pink stay with them through the ages.
        // shortcut: placeholder looks, change them here once Mitch says what the two of them look like
        add(Look(wear: hex(0x4D7792), skin: skin[0], hair: ink), near, -18, 0)
        add(Look(wear: hex(0xE8607A), skin: skin[0], hair: hex(0x6B4030), long: true, flower: true), near, -13, 0)
        add(Look(wear: fur, skin: skin[2], hair: ink, spear: true), cave, 6, 0.4)
        add(Look(wear: tan, skin: skin[1], hair: hex(0x5B393F), long: true), cave, 11, 0.2)
        add(Look(wear: fur, skin: skin[2], hair: ink, kid: true), cave, 16, 0.7)
        add(Look(wear: hide, skin: skin[3], hair: ink), far, -8, 0.1)
        add(Look(wear: tan, skin: skin[0], hair: hex(0xDBD2D0)), far, -25, 0.5)
        // Let them live a couple of minutes unseen, so the town is already busy when it appears.
        for _ in 0..<1200 { step(hour: hour, day: day) }
    }

    // MARK: Living

    public mutating func step(hour: Double, day: Int) {
        self.hour = hour
        self.day = day
        beat += 1
        for i in people.indices where i != 1 { move(i) }
        // She keeps pace beside him, hand in hand.
        people[1].x = people[0].x + 5
        people[1].face = people[0].face
        people[1].doing = people[0].doing
        people[1].heart = people[0].heart
        meet()
        moveCat()
    }

    private func inBed(_ p: Villager) -> Bool { hour >= 22.5 - p.early || hour < 6.5 - p.early }
    private func atFire(_ p: Villager) -> Bool { !inBed(p) && hour >= 18 - p.early }

    private mutating func move(_ i: Int) {
        var p = people[i]
        defer { people[i] = p }
        p.heart = max(0, p.heart - 1)
        p.wait = max(0, p.wait - 1)
        let watch = i == 2 // someone minds the fire all night
        let goal = inBed(p) && !watch ? p.home : inBed(p) || atFire(p) ? p.seat : nil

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
            if p.look.kid || beat % 2 == 0 { p.x += p.face }
            return
        }
        if goal != nil {
            p.doing = goal == p.home ? .asleep : .sitting
            p.face = p.x < fireX ? 1 : -1
            if i == 0 && p.doing == .sitting && p.heart == 0 && Int.random(in: 0..<400, using: &dice) == 0 { p.heart = 24 }
        } else if p.doing == .walking {
            p.doing = .idle
            p.wait = Int.random(in: 16...(p.look.kid ? 32 : 90), using: &dice)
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
                      !inBed(people[a]), !inBed(people[b]), !atFire(people[a]), !atFire(people[b]) else { continue }
                for i in [a, b] {
                    people[i].doing = .idle
                    people[i].wait = 32
                }
                people[a].heart = 24
            }
        }
    }

    /// By day the cat naps somewhere new each day; at night it curls up by the fire.
    private mutating func moveCat() {
        let spots = [(caveX + 10, Canvas.caveRoof(14)), (rackX, 6), (spot(180), 0)]
        let (x, up) = hour >= 9 && hour < 17 ? spots[day % spots.count] : (fireX + 21, 0)
        cat.napping = false
        cat.moving = cat.x != x || cat.up != up
        if cat.x != x {
            if cat.up > 0 { cat.up -= 1; return } // climb down first
            cat.face = x > cat.x ? 1 : -1
            if beat % 2 == 0 { cat.x += cat.face }
        } else if cat.up != up {
            cat.up += up > cat.up ? 1 : -1
        } else {
            cat.napping = !(hour >= 17 && hour < 21) && hour >= 1 // sits up while people are at the fire
            cat.face = up == 0 && x > fireX ? -1 : 1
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
        var c = Canvas(width: width)
        c.meadow()
        for (x, size) in [(168, 7), (232, 5), (75, 4)] { c.tree(spot(x), size: size, far: true) }
        for (x, size) in [(66, 6), (240, 7), (284, 6)] { c.tree(spot(x), size: size) }
        c.cave(caveX)
        for x in tents { c.tent(x) }
        c.dryingRack(rackX)
        c.stones(spot(150))
        c.stones(spot(262))
        for (x, color) in [(56, 0xF0B850), (90, 0xF4F1E4), (157, 0xE8607A), (186, 0xF0B850), (228, 0xF4F1E4), (252, 0xE8607A), (274, 0xF0B850)] {
            c.flower(spot(x), color)
        }
        c.smoke(fireX + 1, ground - (cosy ? 9 : 4), beat: beat)

        for (i, p) in people.enumerated().reversed() where p.doing != .asleep {
            let pose: Pose = p.doing == .sitting ? .sit : p.doing == .walking && beat % 4 < 2 ? .stride : .stand
            c.person(p.x, p.look, face: p.face, pose: pose)
            if i == 0 { // holding hands
                c.dot(p.x + 3, ground - 3, p.look.skin)
                if p.face < 0 { c.dot(p.x + 4, ground - 3, p.look.skin) }
            }
        }
        c.cat(cat.x, ground - 1 - cat.up, cat.moving ? .walk : cat.napping ? .nap : .sit, face: cat.face, beat: beat)
        c.grade(night: night, hearth: fireX, reach: 60)
        c.fire(fireX, size: cosy ? 1 : 0, beat: beat)
        for (i, p) in people.enumerated() where p.heart > 0 && i != 1 && p.doing != .asleep {
            c.heart(p.x + (i == 0 ? 2 : 3), ground - 11 - (24 - p.heart) / 8, big: i == 0)
        }

        let low = 1 - abs(night * 2 - 1) // sunrise and sunset
        let sky = mix(mix(hex(0x9CC7DC), hex(0x202F5B), night), hex(0xF0A070), low * 0.8)
        return c.pixels(tint: sky, strength: 0.2 + 0.14 * night)
    }

    // MARK: Checking

    /// Lives through two days at several widths and stops the program if anything goes wrong.
    public static func check() {
        for width in [240, 300, 360] {
            var town = Town(width: width, hour: 12, day: 0)
            var travelled = 0
            for frame in 0..<48_000 {
                let hour = Double(frame) / 1000, before = town.people[0].x
                town.step(hour: hour.truncatingRemainder(dividingBy: 24), day: Int(hour / 24))
                travelled += abs(town.people[0].x - before)
                precondition(town.people.allSatisfy { $0.x >= 4 && $0.x + 4 < width }, "someone left the town")
                precondition(town.cat.x >= 0 && town.cat.x + 10 < width && town.cat.up >= 0, "the cat left the town")
                precondition(town.people[1].x == town.people[0].x + 5, "the couple were parted")
                switch frame % 24_000 {
                case 3_000: precondition(town.people.filter { $0.doing == .asleep }.count == 6, "everyone but the watch sleeps")
                case 12_000: precondition(!town.people.contains { $0.doing == .asleep || $0.doing == .sitting }, "nobody idles by day")
                case 20_000: precondition(town.people.allSatisfy { $0.doing == .sitting }, "evenings are at the fire")
                default: break
                }
                if frame % 500 == 0 { precondition(town.pixels().count == width * townHeight * 4) }
            }
            precondition(travelled > 500, "nobody walks")
        }
        precondition(night(12) == 0 && night(0) == 1 && night(23) == 1 && night(6.5) == 0)
    }
}
