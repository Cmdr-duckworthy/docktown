/// Rare guests. Click one while it is here and it goes in the album.
public enum Visitor: String, CaseIterable, Codable {
    case whale, circus, ufo, balloon, penguin, wombat, house, band

    public var name: String {
        switch self {
        case .whale: return "Whale"
        case .circus: return "Travelling Circus"
        case .ufo: return "UFO"
        case .balloon: return "Hot-Air Balloon"
        case .penguin: return "Penguin With a Suitcase"
        case .wombat: return "Giant Wombat"
        case .house: return "House on a Truck"
        case .band: return "Marching Band"
        }
    }

    /// Where to look, for whoever has not seen it yet.
    public var hint: String {
        switch self {
        case .whale: return "Only swims up the river in an Australian city"
        case .ufo: return "Comes out after dark"
        case .balloon: return "Drifts over during the day"
        default: return "Passes through during the day or evening"
        }
    }

    var diary: String {
        switch self {
        case .whale: return "A whale took a wrong turn and ended up in the river."
        case .circus: return "The circus came through. The unicyclist only fell off once."
        case .ufo: return "A UFO hung around over the rooftops for a bit, then left."
        case .balloon: return "A hot-air balloon came over really low. Someone dropped a sandwich."
        case .penguin: return "A penguin turned up with a suitcase and asked for directions."
        case .wombat: return "A wombat the size of a car walked down the street. We got out of the way."
        case .house: return "Someone moved house and took the actual house with them."
        case .band: return "The band marched past, a bit out of step."
        }
    }

    /// Two hours in a row share one guess, so a visitor stays for the first 40 minutes of some of them.
    static func due(day: Int, hour: Double) -> Visitor? {
        let block = Int(hour) / 2
        guard block >= 4, block <= 10, hour - Double(block * 2) < 0.67 else { return nil }
        var dice = Dice(state: UInt64(bitPattern: Int64(day &* 131 &+ block &+ 7)))
        guard Double.random(in: 0..<1, using: &dice) < 0.15 else { return nil }
        let willing: [Visitor] = block == 10 ? [.ufo, .ufo, .circus] : block == 9 ? [.circus, .penguin, .wombat, .band] : allCases.filter { $0 != .ufo }
        return willing.randomElement(using: &dice)
    }

    var sprite: Place.Sprite {
        switch self {
        case .whale:
            return .init(rows: ["           s  s     ", "            ss      ", "            s       ", "g  g    gggggggg    ", " gg   gggggggggggg  ", "  gggggggggggggkggg ", "   ggggggwwwwwwwwww "],
                         colors: ["s": 0xDBE8EE, "g": 0x46607C, "w": 0xC5D0D8, "k": 0x33283F])
        case .circus:
            return .init(rows: ["      y               ", "     rrr              ", "   rrwwwrr       yyy  ", " rrwwrrrwwrr     sk   ", "rwwrrwwwrrwwr   bbbb  ", "yyyyyyyyyyyyy  s bb s ",
                                "yrrrryyyrrrry    bb   ", "yrrrryyyrrrry    b b  ", "yyyyyyyyyyyyyKK KKK   ", " KKK     KKK   Ko K   ", " KoK     KoK   K oK   ", " KKK     KKK    KKK   "],
                         colors: ["r": 0xD9482F, "w": 0xF4F1E4, "y": 0xF0B850, "k": 0x33283F, "K": 0x33283F, "o": 0xF0B850, "b": 0x4D7792, "s": 0xC98C61])
        case .ufo:
            return .init(rows: ["     ccc     ", "    cwgcc    ", "    cggcc    ", "  mmmmmmmmm  ", " mlmmlmmlmmlm", "   MMMMMMM   "], colors: ["c": 0x9EDCE0, "w": 0xF9F4F3, "g": 0x7DB85A, "m": 0xC9C6D4, "M": 0x7C7690])
        case .balloon:
            return .init(rows: ["   rrwrr   ", "  rrwwwrr  ", " rrywwwyrr ", " rrywwwyrr ", " rrywwwyrr ", "  rrwwwrr  ", "   rrwrr   ", "    r r    ", "    k k    ", "    bbb    ", "    bBb    "],
                         colors: ["r": 0xE0704A, "w": 0xF4F1E4, "y": 0xF0B850, "k": 0x5B393F, "b": 0xB98A5E, "B": 0x7A5236])
        case .penguin:
            return .init(rows: ["   kkk  ", "  kkwkoo", "  kkkk  ", " kkwww  ", " kkwww  ", "bkkwww  ", "bBkwwk  ", "bB oo o "], colors: ["k": 0x33304A, "w": 0xF9F4F3, "o": 0xF0A03C, "b": 0xA8683C, "B": 0x7A4A2C])
        case .wombat:
            return .init(rows: ["    hhhhhhhh  h h ", "  hhbbbbbbbhhhbbb ", " hbbbbbbbbbbbbbbbb", " bbbbbbbbbbbbbkbbb", "bbbbbbbbbbbbbbbbbn", "bbbbbbbbbbbbbbbbbn", "bbbbbbbbbbbbbbbbd ", " dbbbbbbbbbbbbdd  ", " dddddddddddddd   ", " ddd ddd ddd ddd  ", " ddd ddd ddd ddd  "],
                         colors: ["h": 0xC4A07C, "b": 0x9A7458, "d": 0x6A4C44, "k": 0x33283F, "n": 0x4A3B53])
        case .house:
            return .init(rows: ["    rrrrrrrrrrr         ", "   rRrRrRrRrRrRr        ", "  rrrrrrrrrrrrrrr       ", "   wwwwwwwwwwwww        ", "   wkkwwddwwkkww  yyyy  ", "   wkkwwddwwkkww  yKKyy ", "   wwwwwddwwwwww  yKKyy ",
                                " sssssssssssssssssyyyyyl", " KK KK      KK KK  KK K "],
                         colors: ["r": 0x9A4A3A, "R": 0x7A3A34, "w": 0xF3E4CF, "d": 0x5B393F, "s": 0x7C7690, "y": 0xF0B850, "K": 0x33283F])
        case .band:
            return .init(rows: ["  r       r      yyyy", "  rr      rr    rrywy", "  ks      ks  y ksyy ", "  ss      ssyyy ssy  ", " rrr     rrrsyy rrry ", " rwwww   rrr  y rrry ", " rwwww   rrr    rrr  ", "  bb      bb     bb  ", " b  b     bb    b  b "],
                         colors: ["r": 0xB8302C, "k": 0x33283F, "s": 0xC98C61, "w": 0xF4F1E4, "y": 0xF0C04A, "b": 0x33304A])
        }
    }

    /// The left edge and the row it stands on; nil while the whale is under water.
    func spot(beat: Int) -> (x: Int, bottom: Int)? {
        let lap = beat / 3 % (Town.width + 40) - 30
        switch self {
        case .whale: return beat % 160 < 100 ? (lap, ground + 1) : nil
        case .ufo:
            let sway = beat / 2 % 360
            return (50 + (sway < 180 ? sway : 360 - sway), 8 + beat / 10 % 2)
        case .balloon: return (beat / 6 % (Town.width + 40) - 30, 14 + beat / 24 % 3)
        case .penguin, .band: return (lap, ground - 1 - beat / 3 % 2)
        default: return (lap, ground - 1)
        }
    }

    /// For the album: how wide it is, and its pixels as premultiplied RGBA.
    public var picture: (width: Int, height: Int, pixels: [UInt8]) {
        let sprite = sprite, width = sprite.rows[0].count, height = sprite.rows.count
        var c = Canvas(width: width, now: Moment(hour: 12, day: 0, season: 1.5, event: nil))
        c.sprite(0, bottom: height - 1, sprite)
        return (width, height, Array(c.pixels(tint: ink, strength: 0).prefix(width * height * 4)))
    }

    static func check() {
        var seen: Set<Visitor> = [], days = 0
        for day in 0..<365 {
            let today = stride(from: 0.0, to: 24, by: 0.5).compactMap { due(day: day, hour: $0) }
            seen.formUnion(today)
            days += today.isEmpty ? 0 : 1
        }
        precondition(seen.count == allCases.count && days > 100 && days < 300, "visitors are rare, but all come within a year")
        for v in allCases { precondition(v.sprite.rows.allSatisfy { $0.count == v.sprite.rows[0].count } && v.picture.pixels.count == v.picture.width * v.picture.height * 4, v.rawValue) }
    }
}

extension Canvas {
    mutating func visitor(_ v: Visitor, beat: Int) {
        guard let (x, bottom) = v.spot(beat: beat) else { return }
        if v == .ufo { // its beam
            for y in (bottom + 1)..<ground { for i in (5 - y / 8)...(7 + y / 8) where isEmpty(x + i, y) && dither(x + i, y + beat / 2, 0.35) { light(x + i, y, hex(0xBDF0D0)) } }
        }
        sprite(x, bottom: bottom, v.sprite, within: 5...(width - 6))
    }
}
