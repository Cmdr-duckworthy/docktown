let walls = [0xE9C49B, 0xDBD2D0, 0xB39CA5, 0xCF8F78, 0x9EB6BC, 0xCEB084, 0xF3E4CF].map(hex)
let roofs = [0x9A4A3A, 0xA9A8AE, 0x5F5562, 0xB5653F, 0x5E7A66].map(hex) // painted or bare tin
let glow = hex(0xFFE9A0)

/// `on` is the share of windows that are lit.
extension Canvas {
    private mutating func wall(_ x: Int, _ w: Int, _ h: Int, _ c: Color, side: Int = 2, bottom: Int = ground) {
        for y in (ground - h)..<bottom {
            for i in 0..<w {
                let low = Double(y - ground + h) / Double(h) * 0.35
                dot(x + i, y, i == 0 ? lit(c) : i >= w - side ? dark(c) : dither(x + i, y, low) ? dark(c, 0.22) : c)
            }
        }
    }

    private mutating func window(_ x: Int, _ y: Int, _ on: Bool) {
        if on { light(x, y, glow) } else { dot(x, y, hex(0x4A4A68)) }
    }

    /// A slab shed under one sheet of tin, with its rainwater tank.
    mutating func shed(_ x: Int, _ w: Int) {
        let slab = hex(0xA97F5C), tin = roofs[1], body = w - 5
        shadow(x, width: w, height: 8)
        for i in 0..<body { for y in (ground - 7 + i / 4)..<ground { dot(x + i, y, i % 3 == 2 ? dark(slab, 0.4) : i == 0 ? lit(slab) : slab) } }
        for i in -1...body {
            let y = ground - 9 + (i + 1) / 4
            dot(x + i, y, i % 2 == 0 ? lit(tin, 0.4) : tin)
            dot(x + i, y + 1, dark(tin, 0.6))
        }
        for y in (ground - 4)..<ground { for i in 2...3 { dot(x + i, y, ink) } }
        for i in 0..<4 {
            for y in (ground - 6)..<ground { dot(x + body + 1 + i, y, i == 0 ? lit(tin, 0.5) : i == 3 ? dark(tin) : (ground - y) % 2 == 0 ? dark(tin, 0.25) : tin) }
        }
    }

    /// A timber house up on stumps: tin roof, a verandah along the front and stairs down to the street.
    mutating func house(_ x: Int, _ w: Int, _ h: Int, _ c: Color, _ roof: Color, on: Double) {
        var dice = Dice(state: UInt64(x))
        let floor = ground - 4, rail = hex(0xF9F4F3), door = x + w / 2
        shadow(x, width: w, height: h + 4)
        for y in floor..<ground { for i in 0..<w { dot(x + i, y, y == floor ? lit(wood, 0.45) : i % 4 == 1 ? hex(0xB9A0A0) : mix(ink, plum, 0.6)) } }
        wall(x, w, h, c, bottom: floor)
        for i in 0..<w { dot(x + i, ground - h, dark(c, 0.7)) }
        for i in stride(from: 2, to: w - 2, by: 3) where abs(x + i - door) > 1 {
            let on = Double.random(in: 0..<1, using: &dice) < on
            for y in 2...3 { window(x + i, ground - h + y, on) }
        }
        for y in (ground - h + 2)..<floor { dot(door, y, wood) }
        for i in 0..<w where x + i != door && i % 2 == 0 { dot(x + i, floor - 1, i > w - 3 ? dark(rail, 0.4) : rail) }
        for i in [0, w - 1] { for y in (ground - h + 1)..<floor { dot(x + i, y, i == 0 ? rail : dark(rail, 0.4)) } }
        for j in 0..<4 { for i in 0...1 { dot(door + j + i, floor + j, i == 0 ? lit(wood, 0.7) : lit(wood, 0.3)) } }
        for j in 0..<4 {
            for i in (2 - j * 4 / 3)..<(w - 2 + j * 4 / 3) {
                let tin = j == 0 ? lit(roof, 0.5) : (x + i) % 2 == 0 ? dark(roof, 0.25) : roof
                dot(x + i, ground - h - 4 + j, i > w - 5 + j * 4 / 3 ? dark(roof) : tin)
            }
        }
    }

    /// A shopfront with a stepped parapet and an awning on posts, right across the footpath.
    mutating func shop(_ x: Int, _ w: Int, _ h: Int, _ c: Color, awning: Int, on: Double) {
        var dice = Dice(state: UInt64(x))
        let tin = hex(awning), step = w / 4
        shadow(x, width: w, height: h)
        wall(x, w, h, c)
        for i in 0..<w {
            let top = ground - h - (i >= step && i < w - step ? 3 : 1)
            for y in top..<(ground - h) { dot(x + i, y, y == top ? lit(c, 0.6) : i >= w - step - 2 ? dark(c) : c) }
        }
        for i in (step + 2)..<(w - step - 2) { dot(x + i, ground - h - 1, i % 3 == 2 ? lit(tin, 0.6) : tin) } // the painted name
        for i in stride(from: 2, to: w - 3, by: 3) {
            for y in stride(from: ground - h + 2, to: ground - 8, by: 3) { window(x + i, y, Double.random(in: 0..<1, using: &dice) < on) }
        }
        for i in 1..<(w - 2) { for y in (ground - 5)..<(ground - 1) { if i % 5 == 0 { dot(x + i, y, dark(c, 0.6)) } else { window(x + i, y, on > 0.3) } } }
        for i in -1...w {
            dot(x + i, ground - 7, i % 2 == 0 ? lit(tin, 0.3) : tin)
            dot(x + i, ground - 6, dark(tin, 0.65))
        }
        for i in [-1, w] { for y in (ground - 5)..<ground { dot(x + i, y, hex(0xDBD2D0)) } }
    }

    /// An old brick wool store; the saw teeth on its roof are skylights.
    mutating func woolStore(_ x: Int, _ w: Int, _ h: Int, on: Double) {
        var dice = Dice(state: UInt64(x))
        let brick = hex(0xB0614A)
        shadow(x, width: w, height: h)
        wall(x, w, h, brick)
        for i in 0..<w {
            let tooth = i % 6
            for j in 0..<max(0, 4 - tooth * 4 / 5) { if tooth == 0 { window(x + i, ground - h - 1 - j, on > 0.3) } else { dot(x + i, ground - h - 1 - j, dark(roofs[1], 0.2 + Double(tooth) * 0.08)) } }
            dot(x + i, ground - h, lit(brick, 0.4))
        }
        for i in stride(from: 2, to: w - 3, by: 4) {
            for y in stride(from: ground - h + 2, to: ground - 3, by: 4) {
                let on = Double.random(in: 0..<1, using: &dice) < on
                for a in 0...1 { dot(x + i + a, y, lit(brick, 0.45)); window(x + i + a, y + 1, on); window(x + i + a, y + 2, on) }
            }
        }
    }

    enum Top { case flat, crane, garden }

    mutating func tower(_ x: Int, _ w: Int, _ h: Int, _ color: Color, on: Double, top: Top = .flat, balconies: Bool = false, far: Bool = false) {
        var dice = Dice(state: UInt64(x * 31 + h))
        let c = far ? mix(color, hex(0xA78A9A), 0.5) : color, side = max(2, w / 4)
        if !far { shadow(x, width: w, height: h) }
        wall(x, w, h, c, side: side)
        if balconies { // glass, a pale slab, and a pot plant here and there
            for y in stride(from: ground - h + 2, to: ground - 3, by: 3) {
                for i in 0..<(w - side) {
                    if Double.random(in: 0..<1, using: &dice) < on * 0.7 { light(x + i, y, glow) } else { dot(x + i, y, dark(c, 0.6)) }
                    dot(x + i, y + 1, lit(c, 0.7))
                    if Double.random(in: 0..<1, using: &dice) < 0.2 { dot(x + i, y, hex(0x7D9A5A)) }
                }
            }
        }
        for y in stride(from: ground - h + 2, to: ground - 3, by: 2) where !balconies {
            for i in stride(from: 1, to: w - side, by: 2) {
                let lamp = Double.random(in: 0..<1, using: &dice) < 0.7 ? glow : hex(0xF0B850)
                if Double.random(in: 0..<1, using: &dice) < on { light(x + i, y, lamp) } else { dot(x + i, y, dark(c, 0.45)) }
            }
        }
        for i in 0..<w { dot(x + i, ground - h, i < w - 2 ? lit(c, 0.55) : dark(c, 0.3)) }
        switch top {
        case .flat: break
        case .crane: // still going up
            let red = hex(0xD9713C), top = ground - h - 7
            for y in (top - 1)..<(ground - h) { dot(x + w / 2, y, red) }
            for i in -4...9 { dot(x + w / 2 + i, top, i < -2 ? ink : i % 2 == 0 ? red : dark(red, 0.3)) }
            for y in 1...3 { dot(x + w / 2 + 7, top + y, ink) }
            light(x + w / 2, top - 2, hex(0xD9482F))
        case .garden:
            for i in 0..<(w - 1) { for j in 1...3 where dither(x + i, j, 1.1 - Double(j) * 0.3) { dot(x + i, ground - h - j, hex((i + j) % 3 == 0 ? 0x8FAE56 : 0x5A7A40)) } }
        }
    }

    /// Pineapples, in rows.
    mutating func crops(_ x: Int, _ w: Int) {
        for i in 0..<w { dot(x + i, ground, hex(i % 3 == 0 ? 0x8A4A38 : 0xA65F44)) }
        for i in stride(from: 1, to: w - 3, by: 5) {
            art(x + i, ground - 5, [" g ", "gGg", " y ", "gog", "GGG"], ["g": 0x8FAE56, "G": 0x5A7A40, "y": 0xF0B850, "o": 0xD98A3C])
        }
    }

    mutating func lampPost(_ x: Int, on: Bool) {
        for y in (ground - 7)..<ground { dot(x, y, ink) }
        window(x, ground - 8, on)
        window(x + 1, ground - 7, on)
    }

    mutating func bench(_ x: Int) {
        for i in 0..<11 { dot(x + i, ground - 2, hex(0xA8683C)) }
        for i in [0, 10] { dot(x + i, ground - 1, ink) }
    }

    /// The council barbecue. It stands where the first fire was. `x` is the middle.
    mutating func barbecue(_ x: Int, lit cooking: Bool, beat: Int) {
        shadow(x - 4, width: 9, height: 4)
        for i in -4...4 {
            for y in 1...3 { dot(x + i, ground - y, hex((i + y * 2) % 4 == 0 ? 0x8A4A44 : i > 2 ? 0x8E5A50 : 0xB87460)) }
            dot(x + i, ground - 4, hex(i > 2 ? 0x7C7690 : 0xDBD2D0))
        }
        for i in -1...1 { if cooking { light(x + i, ground - 2, hex((beat / 3 + i) % 3 == 0 ? 0xF08A50 : 0xC4402F)) } else { dot(x + i, ground - 2, ink) } }
        for i in [-3, -2, 0, 1] { dot(x + i, ground - 5, hex((beat / 24 + i) % 2 == 0 ? 0x9A4A3A : 0xB5653F)) } // snags, turned now and then
        smoke(x + 2, ground - 6, beat: beat)
    }

    mutating func bin(_ x: Int) {
        art(x, ground - 5, ["yyyy", "ggGG", "ggG ", "ggG ", "kgG "], ["y": 0xF0B850, "g": 0x5A7A66, "G": 0x3F5B50, "k": 0x33283F])
    }

    mutating func bunting(_ a: Int, _ b: Int, _ colors: [Int] = [0xD9482F, 0xF0B850, 0x4D7792, 0xE8607A]) {
        for x in [a, b] { for y in (ground - 14)..<ground { dot(x, y, wood) } }
        for i in 0..<(b - a) {
            let u = Double(i) / Double(b - a) * 2 - 1, y = ground - 11 - Int((u * u * 3).rounded())
            dot(a + i, y, wood)
            if i % 4 > 1 { dot(a + i, y + 1, hex(colors[i / 4 % colors.count])) }
        }
    }

    /// The ferry, bow to the right.
    mutating func ferry(_ x: Int, beat: Int) {
        for (j, row) in ["     wwwwwwwwwwww    ", "wwwwwkkwkkwkkwkkww   ", " bbbbbbbbbbbbbbbbbbb ", "  wwwwyywwwwwwwwwww  "].enumerated() {
            for (i, letter) in row.enumerated() where letter != " " && x + i > 4 && x + i < width - 5 {
                if letter == "k" { window(x + i, ground - 1 + j, now.hour >= 17 || now.hour < 6.5) } else { dot(x + i, ground - 1 + j, hex(["w": 0xF9F4F3, "b": 0x4D7792, "y": 0xF0B850][letter]!)) }
            }
        }
        for i in 1..<9 where x - i > 4 && x - i < width - 5 && (i + beat / 2) % 3 > 0 { dot(x - i, ground + 2 - i % 2, hex(0xDBD2C0)) }
    }

    /// Sprouts in the first week, buds until the fourth, then flowers that are at their best from week six.
    mutating func planted(_ x: Int, _ color: Int, days: Int) {
        let leaf = hex(0x8FAE56), c = hex(color)
        let stage = days < 7 ? 0 : days < 28 ? 1 : days < 42 ? 2 : 3
        if stage == 0 { return dot(x, ground - 1, leaf) }
        for j in 1..<(2 + stage) { dot(x, ground - j, hex(0x5A7A40)) }
        dot(x + 1, ground - 1, leaf)
        let y = ground - 2 - stage
        if stage == 1 { return dot(x, y, dark(c, 0.3)) }
        for (dx, dy) in [(0, -1), (-1, 0), (1, 0), (0, 1)] { dot(x + dx, y + dy, dx <= 0 ? lit(c, 0.15) : dark(c, 0.15)) }
        dot(x, y, glow)
    }

    mutating func scaffold(_ x: Int, _ w: Int, beat: Int) {
        let plank = hex(0xB98A5E)
        for i in stride(from: 0, through: w, by: 6) { for y in (ground - 16)..<ground { dot(x + i, y, wood) } }
        for y in [ground - 6, ground - 11, ground - 16] { for i in 0...w { dot(x + i, y, plank) } }
        for i in 0..<w where dither(x + i + beat, beat / 2, 0.4) { dot(x + i, ground - 1 - (i * 5 + beat) % 4, hex(0xDBD2D0)) }
    }

    // MARK: The six plots, in every age

    static let plots: [(x: Int, w: Int)] = [(10, 36), (54, 30), (134, 24), (160, 26), (190, 34), (258, 34)]
    /// Where the cat can nap on plots 0, 4 and 5: x, and how far up.
    static let perches: [[(Int, Int)]] = [[(22, 17), (30, 13), (31, 15), (36, 16)], [(200, 0), (210, 13), (210, 17), (210, 12)],
                                          [(266, 0), (262, 13), (262, 16), (271, 17)]]

    mutating func behind(_ plot: Int, age: Int, on: Double) {
        let (x, w) = Canvas.plots[plot]
        if age == 1 && plot != 2 { tree(x + w / 2 + 4, size: 5, far: true) }
        if age >= 2 { tower(x + w / 3, 11, (age == 2 ? 11 : 17) + plot % 3 * 2, walls[(plot * 3 + 2) % 7], on: on * 0.4, far: true) }
        if age == 3 { tower(x + w - 8, 10, 20 - plot % 2 * 6, walls[plot % 7], on: on * 0.4, far: true) }
    }

    mutating func plot(_ plot: Int, age: Int, on: Double, hour: Double, beat: Int) {
        switch (plot, age) {
        case (0, 0): cave(14)
        case (0, 1): shed(12, 13); house(28, 15, 9, walls[0], roofs[3], on: on)
        case (0, 2): house(10, 15, 10, walls[4], roofs[1], on: on); shop(28, 17, 12, walls[0], awning: 0x5E7A66, on: on)
        case (0, _): tower(10, 13, 22, walls[4], on: on, top: .garden, balconies: true); tower(25, 9, 20, walls[1], on: on, top: .crane); tower(36, 11, 16, walls[3], on: on)
        case (1, 0): tree(75, size: 4, far: true); tree(66, size: 6)
        case (1, 1): shed(54, 13); tree(74, size: 6)
        case (1, 2): house(54, 15, 10, walls[5], roofs[4], on: on); tree(77, size: 5)
        case (1, _): woolStore(53, 19, 11, on: on); tower(72, 12, 19, walls[5], on: on, balconies: true)
        case (2, 0): awning(135); stones(150)
        // The couple's place. Everything round it is rebuilt; this house is not for sale.
        case (2, _):
            if age == 1 { palm(137, 10) } else if age == 2 { tree(137, size: 5) } else { tower(131, 9, 25, walls[2], on: on, balconies: true) }
            house(142, 15, 9, walls[6], roofs[0], on: on)
        case (3, 0): tree(168, size: 7)
        case (3, 1): crops(162, 22)
        case (3, 2): shop(163, 20, 10, walls[3], awning: 0x4D7792, on: on)
        case (3, _): shop(162, 14, 9, walls[6], awning: 0x9A2C34, on: on); tower(177, 10, 21, walls[5], on: on, top: .garden)
        case (4, 0): awning(196); dryingRack(212)
        case (4, 1): shed(190, 13); house(207, 15, 9, walls[3], roofs[1], on: on)
        case (4, 2): house(190, 15, 10, walls[1], roofs[3], on: on); shop(207, 16, 14, walls[3], awning: 0xF0B850, on: on)
        case (4, _): tower(190, 13, 25, walls[6], on: on, balconies: true); shop(205, 18, 9, walls[4], awning: 0x5E7A66, on: on)
        case (5, 0): stones(262); tree(284, size: 6)
        case (5, 1): house(259, 15, 9, walls[4], roofs[4], on: on); tree(284, size: 7)
        case (5, 2): shop(259, 15, 13, walls[2], awning: 0xD9713C, on: on); house(277, 15, 9, walls[0], roofs[1], on: on)
        default: tower(258, 10, 20, walls[1], on: on, top: .crane); tower(270, 13, 17, walls[3], on: on, balconies: true); tower(284, 9, 21, walls[0], on: on, top: .garden)
        }
    }
}
