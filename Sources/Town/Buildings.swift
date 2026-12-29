let walls = [0xE9C49B, 0xDBD2D0, 0xB39CA5, 0xCF8F78, 0x9EB6BC, 0xCEB084, 0xF3E4CF].map(hex)
let roofs = [0x9A4A3A, 0x7A4A50, 0x5F5562, 0xA8683C, 0x4D6070].map(hex)
let glow = hex(0xFFE9A0)

/// `on` is the share of windows that are lit.
extension Canvas {
    private mutating func wall(_ x: Int, _ w: Int, _ h: Int, _ c: Color, side: Int = 2) {
        for y in (ground - h)..<ground {
            for i in 0..<w {
                let low = Double(y - ground + h) / Double(h) * 0.35
                dot(x + i, y, i == 0 ? lit(c) : i >= w - side ? dark(c) : dither(x + i, y, low) ? dark(c, 0.22) : c)
            }
        }
    }

    private mutating func window(_ x: Int, _ y: Int, _ on: Bool) {
        if on { light(x, y, glow) } else { dot(x, y, hex(0x4A4A68)) }
    }

    mutating func hut(_ x: Int, _ w: Int) {
        let thatch = hex(0xC79A55)
        shadow(x, width: w, height: 9)
        wall(x + 1, w - 2, 4, hex(0xA97F5C))
        for j in 0..<6 {
            let half = 1 + j * (w / 2 + 1) / 6
            for i in -half...half {
                let c = i * 3 < -half ? lit(thatch) : i * 3 < half ? thatch : dark(thatch, 0.45)
                dot(x + w / 2 + i, ground - 10 + j, (i * 3 + j * 5) % 7 == 0 ? dark(c, 0.3) : c)
            }
        }
        for y in (ground - 3)..<ground { dot(x + w / 2, y, ink) }
    }

    mutating func house(_ x: Int, _ w: Int, _ h: Int, _ c: Color, _ roof: Color, on: Double) {
        var dice = Dice(state: UInt64(x))
        shadow(x, width: w, height: h + 4)
        wall(x, w, h, c)
        for i in 0..<2 { for y in 2..<7 { dot(x + w - 4 + i, ground - h - y, dark(hex(0xCF8F78), 0.5 * Double(i))) } }
        for j in 0..<4 {
            for i in (2 - j)..<(w + 1 - (3 - j) / 2) {
                let tile = j == 0 ? lit(roof, 0.45) : (i + j * 2) % 4 == 0 ? dark(roof, 0.35) : roof
                dot(x + i, ground - h - 4 + j, i > w - 2 ? dark(roof) : tile)
            }
        }
        for i in 0..<w { dot(x + i, ground - h, dark(c, 0.75)) }
        for i in stride(from: 2, to: w - 3, by: 3) {
            window(x + i, ground - h + 2, Double.random(in: 0..<1, using: &dice) < on)
            dot(x + i, ground - h + 3, dark(c, 0.5))
        }
        for y in (ground - 3)..<ground { dot(x + (w % 2 == 1 ? w / 3 : w / 2), y, wood) }
    }

    mutating func shop(_ x: Int, _ w: Int, _ h: Int, _ c: Color, awning: Int, on: Double) {
        var dice = Dice(state: UInt64(x))
        shadow(x, width: w, height: h)
        wall(x, w, h, c)
        for i in -1...w { dot(x + i, ground - h - 1, i < w - 2 ? lit(c, 0.5) : dark(c)) }
        for i in stride(from: 2, to: w - 3, by: 3) {
            for y in stride(from: ground - h + 2, to: ground - 6, by: 3) { window(x + i, y, Double.random(in: 0..<1, using: &dice) < on) }
        }
        for i in 0..<(w - 1) {
            let stripe = hex(i % 3 == 0 ? 0xF4F1E4 : awning)
            dot(x + i, ground - 5, stripe)
            dot(x + i, ground - 4, dark(stripe, 0.3))
            guard i >= 1 && i < w - 3 else { continue }
            for y in [ground - 3, ground - 2] { if i % 4 == 0 { dot(x + i, y, dark(c, 0.6)) } else { window(x + i, y, on > 0.3) } }
        }
    }

    enum Top { case flat, mast, chimney }

    mutating func tower(_ x: Int, _ w: Int, _ h: Int, _ color: Color, on: Double, top: Top = .flat, far: Bool = false) {
        var dice = Dice(state: UInt64(x * 31 + h))
        let c = far ? mix(color, hex(0xA78A9A), 0.5) : color, side = max(2, w / 4)
        if !far { shadow(x, width: w, height: h) }
        wall(x, w, h, c, side: side)
        for y in stride(from: ground - h + 2, to: ground - 3, by: 2) {
            for i in stride(from: 1, to: w - side, by: 2) {
                let lamp = Double.random(in: 0..<1, using: &dice) < 0.7 ? glow : hex(0xF0B850)
                if Double.random(in: 0..<1, using: &dice) < on { light(x + i, y, lamp) } else { dot(x + i, y, dark(c, 0.45)) }
            }
        }
        for i in 0..<w { dot(x + i, ground - h, i < w - 2 ? lit(c, 0.55) : dark(c, 0.3)) }
        switch top {
        case .flat: break
        case .mast:
            for i in 1..<4 { dot(x + w / 3, ground - h - i, ink) }
            light(x + w / 3, ground - h - 4, hex(0xD9482F))
        case .chimney:
            for i in 0..<3 { for j in 1..<4 { dot(x + 1 + i, ground - h - j, dark(hex(0xCF8F78), 0.15 + 0.2 * Double(i))) } }
        }
    }

    /// The clock tells the real time, as near as nine pixels can.
    mutating func clockTower(_ x: Int, hour: Double) {
        let stone = walls[5], roof = roofs[4]
        shadow(x, width: 8, height: 19)
        wall(x, 8, 19, stone)
        for y in stride(from: ground - 12, to: ground - 1, by: 2) { for i in [1, 3, 5] { dot(x + i, y, dark(stone, 0.2)) } }
        for j in 0..<5 { for i in -j...min(j + 1, 4) { dot(x + 4 + i, ground - 24 + j, i < 0 ? lit(roof) : dark(roof, 0.3)) } }
        for i in 0..<3 { for j in 0..<3 { light(x + 2 + i, ground - 17 + j, hex(0xFFFDF5)) } }
        dot(x + 3, ground - 16, ink)
        let around = [(0, -1), (1, -1), (1, 0), (1, 1), (0, 1), (-1, 1), (-1, 0), (-1, -1)]
        let hand = around[Int((hour.truncatingRemainder(dividingBy: 12) / 12 * 8).rounded()) % 8]
        dot(x + 3 + hand.0, ground - 16 + hand.1, ink)
    }

    mutating func crops(_ x: Int, _ w: Int) {
        for i in 0..<w {
            if i % 2 == 0 {
                dot(x + i, ground - 1, hex(0x5A7A40))
                dot(x + i, ground - 2, hex(0x8FAE56))
                dot(x + i, ground - 3, hex(i % 3 == 0 ? 0xB9A55C : 0xD9A93C))
            }
            dot(x + i, ground, i % 3 == 0 ? wood : hex(0x78605B))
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

    /// `x` is the middle.
    mutating func fountain(_ x: Int, beat: Int) {
        for i in -5...5 {
            dot(x + i, ground - 1, hex(i < 2 ? 0xA99AB4 : 0x5D5882))
            dot(x + i, ground - 2, hex(abs(i) == 5 ? 0xCFADA1 : (i + beat / 2) % 3 == 0 ? 0xDBE8EE : 0x7CC7C4))
        }
        for y in 3...6 { dot(x, ground - y, hex(0xDBE8EE)) }
        for side in [-1, 1] {
            let drop = (beat / 2 + side) % 3
            dot(x + side, ground - 6 + drop / 2, hex(0xDBE8EE))
            dot(x + side * 2, ground - 5 + drop, hex(0x7CC7C4))
        }
    }

    mutating func bunting(_ a: Int, _ b: Int, _ colors: [Int] = [0xD9482F, 0xF0B850, 0x4D7792, 0xE8607A]) {
        for x in [a, b] { for y in (ground - 14)..<ground { dot(x, y, wood) } }
        for i in 0..<(b - a) {
            let u = Double(i) / Double(b - a) * 2 - 1, y = ground - 11 - Int((u * u * 3).rounded())
            dot(a + i, y, wood)
            if i % 4 > 1 { dot(a + i, y + 1, hex(colors[i / 4 % colors.count])) }
        }
    }

    mutating func car(_ x: Int, _ color: Int) {
        let c = hex(color)
        for i in 0..<8 where x + i > 3 && x + i < width - 4 {
            dot(x + i, ground + 1, i < 6 ? c : dark(c))
            dot(x + i, ground, i < 6 ? lit(c, 0.3) : dark(c, 0.3))
            if i > 1 && i < 6 { dot(x + i, ground - 1, i == 4 ? ink : hex(0x9EB6BC)) }
            if i == 1 || i == 6 { dot(x + i, ground + 2, ink) }
            if i == 7 { light(x + i, ground, glow) }
        }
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
    static let perches: [[(Int, Int)]] = [[(24, 17), (29, 10), (29, 13), (36, 16)], [(212, 6), (209, 11), (210, 15), (206, 10)],
                                          [(266, 0), (262, 10), (261, 14), (271, 17)]]

    mutating func behind(_ plot: Int, age: Int, on: Double) {
        let (x, w) = Canvas.plots[plot]
        if age == 1 && plot != 2 { tree(x + w / 2 + 4, size: 5, far: true) }
        if age >= 2 { tower(x + w / 3, 11, (age == 2 ? 11 : 17) + plot % 3 * 2, walls[(plot * 3 + 2) % 7], on: on * 0.4, far: true) }
        if age == 3 { tower(x + w - 8, 10, 20 - plot % 2 * 6, walls[plot % 7], on: on * 0.4, far: true) }
    }

    mutating func plot(_ plot: Int, age: Int, on: Double, hour: Double, beat: Int) {
        switch (plot, age) {
        case (0, 0): cave(14)
        case (0, 1): hut(12, 11); house(28, 13, 6, walls[0], roofs[3], on: on)
        case (0, 2): house(10, 13, 8, walls[0], roofs[0], on: on); shop(27, 17, 12, walls[4], awning: 0xD9482F, on: on)
        case (0, _): tower(10, 13, 22, walls[4], on: on, top: .chimney); tower(25, 9, 27, walls[1], on: on, top: .mast); tower(36, 11, 16, walls[3], on: on)
        case (1, 0): tree(75, size: 4, far: true); tree(66, size: 6)
        case (1, 1): hut(54, 9); tree(74, size: 6)
        case (1, 2): house(54, 13, 9, walls[6], roofs[2], on: on); tree(76, size: 5)
        case (1, _): tower(54, 12, 19, walls[3], on: on, top: .chimney); shop(68, 16, 9, walls[5], awning: 0xD9482F, on: on)
        case (2, 0): tent(136); stones(150)
        case (2, 1): house(137, 16, 7, walls[6], roofs[0], on: on); smoke(150, ground - 14, beat: beat)
        case (2, 2): clockTower(137, hour: hour); tree(151, size: 5)
        case (2, _): tower(134, 14, 24, walls[2], on: on); tower(149, 9, 27, walls[4], on: on, top: .mast)
        case (3, 0): tree(168, size: 7, far: true)
        case (3, 1): crops(162, 22)
        case (3, 2): shop(163, 20, 10, walls[3], awning: 0x4D7792, on: on)
        case (3, _): shop(161, 15, 9, walls[6], awning: 0x9A2C34, on: on); tower(177, 10, 21, walls[5], on: on, top: .chimney)
        case (4, 0): tent(196); dryingRack(212)
        case (4, 1): hut(190, 11); house(207, 15, 7, walls[3], roofs[1], on: on)
        case (4, 2): house(190, 13, 9, walls[3], roofs[2], on: on); shop(207, 15, 14, walls[1], awning: 0x7D9A5A, on: on)
        case (4, _): tower(190, 13, 25, walls[6], on: on); shop(205, 18, 9, walls[4], awning: 0xF0B850, on: on)
        case (5, 0): stones(262); tree(284, size: 6)
        case (5, 1): house(260, 13, 6, walls[0], roofs[0], on: on); tree(284, size: 7)
        case (5, 2): shop(259, 15, 13, walls[2], awning: 0xF0B850, on: on); house(277, 14, 8, walls[6], roofs[3], on: on)
        default: tower(258, 10, 23, walls[1], on: on); tower(270, 13, 17, walls[3], on: on); tower(284, 9, 20, walls[0], on: on, top: .chimney)
        }
    }
}
