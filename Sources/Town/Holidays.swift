import Foundation

public enum Occasion: Hashable {
    case birthday, newYearsEve, newYearsDay, lunarNewYear, easter, halloween, christmas
    case national([Int]) // the colours to hang up
    case party, banner(Int) // from the Mac's calendar; a banner is in the calendar's own colour

    /// What is being celebrated on this day, where the Mac is. The time zone says which country that is.
    public static func on(_ date: Date, zone: TimeZone) -> Set<Occasion> {
        var calendar = Calendar(identifier: .gregorian), chinese = Calendar(identifier: .chinese)
        calendar.timeZone = zone
        chinese.timeZone = zone
        let year = calendar.component(.year, from: date), month = calendar.component(.month, from: date), day = calendar.component(.day, from: date)
        var found: Set<Occasion> = []
        switch (month, day) {
        case (12, 31): found.insert(.newYearsEve)
        case (1, 1): found.insert(.newYearsDay)
        case (10, 25...31): found.insert(.halloween)
        case (12, 14...26): found.insert(.christmas)
        default: break
        }
        // From the eve to the third day. A leap month 1 does not count, and never happens this century.
        let lunar = chinese.dateComponents([.month, .day], from: date), eve = chinese.dateComponents([.month, .day], from: date.addingTimeInterval(86_400))
        if (lunar.month == 1 && lunar.day! <= 3) || (eve.month == 1 && eve.day == 1) { found.insert(.lunarNewYear) }
        if (month, day) == easterSunday(year) { found.insert(.easter) }
        if let country = countries.first(where: { country in country.month == month && country.day == day && country.zones.contains { zone.identifier.hasPrefix($0) } }) {
            found.insert(.national(country.colors))
        }
        return found
    }

    // shortcut: a short list of fixed national days, add a line for each country that is missed
    private static let countries: [(zones: [String], month: Int, day: Int, colors: [Int])] = [
        (["Australia/"], 1, 26, [0x2F7A4F, 0xF0B850]),
        (["Pacific/Auckland"], 2, 6, [0x33283F, 0xF4F1E4, 0xD9482F]),
        (["Europe/London"], 11, 5, [0xEF6A3C, 0xF0B850]), // Bonfire Night
        (["Europe/Dublin"], 3, 17, [0x2F7A4F, 0xF4F1E4, 0xEF6A3C]),
        (["America/New_York", "America/Detroit", "America/Chicago", "America/Denver", "America/Phoenix", "America/Los_Angeles", "America/Anchorage",
          "America/Indiana", "America/Kentucky", "America/Boise", "Pacific/Honolulu"], 7, 4, [0xD9482F, 0xF4F1E4, 0x4D7792]),
        (["America/Toronto", "America/Vancouver", "America/Edmonton", "America/Winnipeg", "America/Halifax", "America/Regina", "America/St_Johns"], 7, 1, [0xD9482F, 0xF4F1E4]),
        (["Europe/Paris"], 7, 14, [0x4D7792, 0xF4F1E4, 0xD9482F]),
        (["Europe/Berlin"], 10, 3, [0x33283F, 0xD9482F, 0xF0B850]),
        (["Asia/Kolkata", "Asia/Calcutta"], 8, 15, [0xEF6A3C, 0xF4F1E4, 0x2F7A4F]),
        (["Asia/Singapore"], 8, 9, [0xD9482F, 0xF4F1E4]),
    ]

    /// The usual sum for the Gregorian calendar.
    static func easterSunday(_ year: Int) -> (Int, Int) {
        let a = year % 19, b = year / 100, c = year % 100
        let h = (19 * a + b - b / 4 - (b - (b + 8) / 25 + 1) / 3 + 15) % 30
        let l = (32 + 2 * (b % 4) + 2 * (c / 4) - h - c % 4) % 7
        let n = h + l - 7 * ((a + 11 * h + 22 * l) / 451) + 114
        return (n / 31, n % 31 + 1)
    }

    static func check() {
        func on(_ y: Int, _ m: Int, _ d: Int, _ zone: String = "Australia/Brisbane") -> Set<Occasion> {
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = TimeZone(identifier: zone)!
            return Occasion.on(calendar.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!, zone: calendar.timeZone)
        }
        precondition(on(2026, 12, 29).isEmpty && on(2026, 12, 31) == [.newYearsEve] && on(2027, 1, 1) == [.newYearsDay])
        precondition(on(2027, 3, 28) == [.easter] && on(2026, 4, 5) == [.easter] && on(2024, 3, 31) == [.easter])
        precondition(on(2027, 2, 5) == [.lunarNewYear] && on(2027, 2, 6) == [.lunarNewYear] && on(2027, 2, 9).isEmpty && on(2026, 2, 17) == [.lunarNewYear])
        precondition(on(2027, 1, 26) == [.national([0x2F7A4F, 0xF0B850])] && on(2027, 1, 26, "Europe/London").isEmpty)
        precondition(on(2027, 7, 4, "America/New_York").count == 1 && on(2027, 7, 4).isEmpty)
        precondition(on(2027, 12, 25) == [.christmas] && on(2027, 10, 31) == [.halloween])
    }
}

/// How the town dresses up.
extension Canvas {
    enum Hat { case party(Int), santa, witch }

    /// `x` is the left edge of the head and `y` the row above it.
    mutating func hat(_ x: Int, _ y: Int, _ hat: Hat, face: Int) {
        switch hat {
        case .party(let color): art(x, y - 1, [" w ", "ccc"], ["w": 0xF4F1E4, "c": color])
        case .santa: art(x - 1, y - 1, [" rr  ", "wrrr "], ["w": 0xF9F4F3, "r": 0xD9482F], flip: face < 0)
        case .witch: art(x - 1, y - 2, ["  k  ", " kpk ", "kkkkk"], ["k": 0x33283F, "p": 0xB39AD0])
        }
    }

    mutating func cake(_ x: Int, beat: Int) {
        art(x, ground - 4, ["ppppppp", "wpwpwpw", "wwwwwww", "tttttt "], ["p": 0xE8607A, "w": 0xF9F4F3, "t": 0xA8683C])
        for i in [1, 3, 5] {
            dot(x + i, ground - 5, hex(0x7CC7C4))
            light(x + i, ground - 6, hex((beat / 2 + i) % 3 == 0 ? 0xF08A50 : 0xFFE9A0))
        }
    }

    mutating func balloons(_ x: Int, beat: Int) {
        for (i, color) in [0xE8607A, 0xF0B850, 0x7CC7C4].enumerated() {
            let y = ground - 20 + i % 2 * 3 + (beat / 8 + i) % 2, cx = x - 3 + i * 3
            art(cx - 1, y, ["lcc", "ccc", " c "], ["c": color, "l": 0xF4F1E4])
            for j in 3..<7 { dot(cx, y + j, hex(0xDBD2D0)) }
        }
    }

    mutating func confetti(_ a: Int, _ b: Int, beat: Int) {
        for i in 0..<24 {
            dot(a + (i * 29 + beat / 6 % 2) % (b - a), (i * 11 + beat / 2) % (ground - 2), hex([0xE8607A, 0xF0B850, 0x7CC7C4, 0xF4F1E4][i % 4]))
        }
    }

    mutating func fireworks(beat: Int, every gap: Int) {
        let spots = [(48, 9), (98, 7), (152, 10), (205, 7), (252, 9), (125, 12)], colors = [0xFF9A5C, 0xFFE9A0, 0xA8ECE6, 0xFFC4D2, 0xE6F08A]
        for (i, spot) in spots.enumerated() {
            let round = (beat + i * gap * 5) / (gap * 6), age = (beat + i * gap * 5) % (gap * 6)
            let color = hex(colors[(i + round) % 5]), x = spot.0 + round * 13 % 22 - 11
            if age < 8 {
                light(x, ground - 4 - age * (ground - 4 - spot.1) / 8, color)
            } else if age < 18 {
                let r = min(6, age - 7)
                for (dx, dy) in [(0, -3), (2, -2), (3, 0), (2, 2), (0, 3), (-2, 2), (-3, 0), (-2, -2)] {
                    light(x + dx * r / 3, spot.1 + dy * r / 4 + max(0, age - 14) / 2, color)
                    if age < 14 { light(x + dx * r / 6, spot.1 + dy * r / 8, color) }
                }
            }
        }
    }

    mutating func christmasTree(_ x: Int, beat: Int, presents: Bool) {
        let leaf = hex(0x3F6B4A)
        dot(x, ground - 1, wood)
        for j in 0..<11 {
            let half = j < 4 ? j / 2 : j < 7 ? j - 3 : j - 5
            for i in -half...half { dot(x + i, ground - 12 + j, i < -half / 2 ? lit(leaf, 0.3) : i > half / 2 ? dark(leaf) : leaf) }
        }
        for (i, spot) in [(0, 2), (-1, 4), (1, 5), (-2, 6), (0, 7), (2, 8), (-3, 9), (3, 10), (-1, 9)].enumerated() {
            light(x + spot.0, ground - 12 + spot.1, hex([0xD9482F, 0xFFE9A0, 0x7CC7C4][(i + beat / 6) % 3]))
        }
        light(x, ground - 13, hex(0xFFE9A0))
        light(x, ground - 14, hex(0xF0B850))
        if presents {
            art(x - 8, ground - 3, ["y ", "ryr", "ryr"], ["r": 0xD9482F, "y": 0xF0B850])
            art(x + 5, ground - 2, ["bwb", "bwb"], ["b": 0x4D7792, "w": 0xF4F1E4])
        }
    }

    /// Fairy lights along everything that stands tall.
    mutating func fairyLights(beat: Int) {
        for x in stride(from: 8, to: width - 8, by: 3) {
            guard let y = (6..<(ground - 5)).first(where: { !isEmpty(x, $0) }), (x / 3 + beat / 8) % 4 != 0 else { continue }
            light(x, y, hex([0xD9482F, 0xFFE9A0, 0x7CC7C4, 0xE8607A][x / 3 % 4]))
        }
    }

    /// Christmas in the southern summer.
    mutating func beach(_ x: Int) {
        for i in -1..<13 { dot(x + i, ground, hex(0xF3D9B0)) }
        for y in (ground - 8)..<ground { dot(x + 5, y, wood) }
        art(x, ground - 11, ["   rwr     ", " rrwwwrr   ", "rrrwwwrrr  "], ["r": 0xD9482F, "w": 0xF4F1E4])
        art(x + 8, ground - 2, [" b ", "bwb"], ["b": 0x7CC7C4, "w": 0xF4F1E4])
    }

    mutating func pumpkin(_ x: Int) {
        art(x, ground - 4, ["  g  ", " ooo ", "o o o", "ooooo"], ["o": 0xEF6A3C, "g": 0x5A7A40])
        for i in [1, 3] { light(x + i, ground - 2, glow) }
    }

    mutating func bats(beat: Int) {
        for i in 0..<4 {
            let x = (beat + i * 83) % (width + 20) - 10, y = 4 + i * 3 + (beat / 5 + i) % 3
            art(x, y, beat / 2 % 2 == 0 ? ["k   k", " kkk "] : [" kkk ", "k   k"], ["k": 0x33283F])
        }
    }

    mutating func egg(_ x: Int, _ i: Int) {
        let c = [0xF2BCC6, 0x7CC7C4, 0xF0B850, 0xB39AD0][i % 4]
        dot(x, ground - 2, lit(hex(c)))
        dot(x, ground - 1, hex(c))
        dot(x + 1, ground - 1, dark(hex(c), 0.25))
    }

    mutating func bunny(_ x: Int, face: Int, beat: Int) {
        art(x, ground - 5 - (beat % 6 < 3 ? 1 : 0), ["   w w", "   wpw", "  wwkw", "wwwwww", " ww ww"], ["w": 0xF9F4F3, "p": 0xE8607A, "k": 0x33283F], flip: face < 0)
    }

    mutating func redLanterns() {
        for x in stride(from: 6, to: width - 8, by: 9) {
            let y = ground - 21 + x / 9 % 2
            for i in 0..<9 { dot(x + i, y - 1 + (i > 2 && i < 6 ? 1 : 0), wood) }
            for i in 0..<3 {
                light(x + i, y + 1, hex(0xD9482F))
                light(x + i, y + 2, hex(i == 1 ? 0xEF6A3C : 0xD9482F))
            }
            dot(x + 1, y + 3, hex(0xF0B850))
        }
    }

    /// `x` is the tail; the dancers are the legs underneath.
    mutating func dragon(_ x: Int, face: Int, beat: Int) {
        for i in 0..<34 {
            let y = ground - 6 - [0, 1, 2, 2, 1, 0][(i / 2 + beat / 2) % 6], c = hex(i / 3 % 2 == 0 ? 0xD9482F : 0xF0B850), px = face > 0 ? x + i : x + 38 - i
            light(px, y, c)
            light(px, y + 1, dark(c, 0.3))
            if i % 6 == 2 { for j in (y + 2)..<ground { dot(px + (j == ground - 1 && beat % 4 < 2 ? 1 : 0), j, hex(0x4D7792)) } }
        }
        art(face > 0 ? x + 33 : x, ground - 11, ["y y  ", "rrrr ", "rkryy", "rrrrr", "yrww "], ["r": 0xD9482F, "y": 0xF0B850, "k": 0x33283F, "w": 0xF4F1E4], flip: face < 0, glow: true)
    }
}
