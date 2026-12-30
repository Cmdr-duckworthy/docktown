/// Things that only happen on some days.
extension Canvas {
    mutating func fallenLeaves(_ amount: Double, beat: Int) {
        guard amount > 0 else { return }
        let colors = now.season < 1 ? [now.place.look.blossom.1, now.place.look.blossom.0, now.place.look.blossom.1] : [0xD9713C, 0xF0B850, 0x9A4A3A] // petals in spring
        for x in 6..<(width - 6) where (x * 37) % 100 < Int(amount * 30) {
            dot(x, ground - (x % 11 == 0 ? 1 : 0), hex(colors[x % 3]))
        }
        for i in 0..<6 { // and a few still on their way down
            let age = (beat + i * 17) % 100
            guard age < 28 else { continue }
            dot([64, 73, 168, 226, 281, 286][i] + age / 5 + age / 3 % 2, ground - 12 + age * 12 / 28, hex(colors[i % 2]))
        }
    }

    mutating func falling(snow: Bool, beat: Int) {
        for i in 0..<(snow ? 45 : 60) {
            let y = (i * 23 + (snow ? beat / 2 : beat * 3)) % ground, x = 8 + (i * 37 + (snow ? (beat / 6 + i) % 3 : -y / 3)) % (width - 16)
            if snow { dot(x, y, hex(0xF9F4F3)) } else { for j in 0..<2 { dot(x, y - j, hex(0x9EC4D8)) } }
        }
    }

    /// `x` is the left edge, nine wide.
    mutating func umbrella(_ x: Int) {
        art(x, ground - 11, ["   rrr   ", " rrwrwrr ", "rrwwrwwrr", "r   k   r"], ["r": 0xD9482F, "w": 0xF4F1E4, "k": 0x33283F])
    }

    mutating func picnic(_ x: Int) {
        for i in 0..<18 { for j in 0..<2 { dot(x + i + j, ground + j, hex(i % 5 == 2 ? 0xF0B850 : (i + j) % 5 < 2 ? 0x3F5B50 : 0x5E7A66)) } }
        art(x + 12, ground - 4, ["wwwww", "bbbbB", "bwwbB", "bbbbB"], ["w": 0xF9F4F3, "b": 0x4D7792, "B": 0x3A5570]) // the esky
    }

    mutating func snowman(_ x: Int) {
        art(x, ground - 8, [" yyy ", "yyyyy", " kkkk", " wwwo", " www ", "wbwbd", "wwbwd", "wwwwd"], // dressed for the beach
            ["k": 0x33283F, "w": 0xF9F4F3, "d": 0xCBD5DB, "o": 0xEF6A3C, "y": 0xF0B850, "b": 0x4D7792])
    }

    /// A ball thrown between two people, there and back.
    mutating func volley(_ a: Int, _ b: Int, snow: Bool, beat: Int) {
        let u = Double(beat % 12) / 12, there = beat / 12 % 2 == 0
        let x = a + Int(Double(b - a) * (there ? u : 1 - u)), y = ground - 5 - Int(u * (1 - u) * 20)
        for i in 0..<(snow ? 2 : 4) { dot(x + (there ? -i : i), y + (snow ? 0 : i / 2), hex(snow ? 0xF9F4F3 : 0x7CC7C4)) }
        if snow { for i in 0..<2 { dot(x + i, y - 1, hex(0xF9F4F3)) } }
    }

    mutating func lanterns(_ a: Int, _ b: Int, beat: Int) {
        for x in [a, b] { for y in (ground - 16)..<ground { dot(x, y, wood) } }
        for x in a...b {
            let u = Double(x - a) / Double(b - a) * 2 - 1, y = ground - 13 - Int((u * u * 3).rounded())
            dot(x, y, wood)
            guard (x - a) % 9 == 5 else { continue }
            let c = hex([0xF0B850, 0xEF6A3C, 0xE8607A][(x - a) / 9 % 3])
            for i in -1...1 { light(x + i, y + 1, c); light(x + i, y + 2, i == 0 ? glow : c); light(x + i, y + 3, c) }
        }
    }

    mutating func fireflies(beat: Int) {
        for i in 0..<16 where (beat / 4 + i * 5) % 9 < 5 {
            light(20 + (i * 47 + (beat / 5 + i) % 7) % (width - 40), ground - 3 - (i * 5 + beat / 7 % 3) % 12, hex(0xE6F08A))
        }
    }

    mutating func stars(beat: Int) {
        for i in 0..<40 where (i + beat / 5) % 6 > 0 {
            let x = 10 + (i * 71) % (width - 20), y = (i * i * 5 + i) % 17
            if isEmpty(x, y) { light(x, y, hex(i % 3 == 0 ? 0xFFE9A0 : 0xFFFDF5)) }
        }
        for y in 0..<7 { for x in 0..<7 where (x - 3) * (x - 3) + (y - 3) * (y - 3) < 11 && (x - 5) * (x - 5) + (y - 2) * (y - 2) > 8 { light(116 + x, 1 + y, glow) } }
        let age = beat % 90
        guard age < 14 else { return }
        for i in 0..<8 where isEmpty(60 + age * 3 - i, 1 + age - i / 2) { light(60 + age * 3 - i, 1 + age - i / 2, hex(i < 3 ? 0xFFFDF5 : 0xA8B8DC)) }
    }

    mutating func telescope(_ x: Int) {
        for (i, y) in [(2, 1), (2, 2), (1, 3), (3, 3), (1, 4), (3, 4), (0, 2), (4, 2), (0, 1), (4, 1), (2, 5)] { dot(x + i, ground - y, ink) }
        for i in 0..<5 { dot(x + i, ground - 5 - i, hex(0xDBD2D0)); dot(x + i + 1, ground - 5 - i, hex(0x7C7690)) }
    }
}
