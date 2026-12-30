/// Things that stand still. `x` is always the left edge unless noted.
extension Canvas {
    /// Grass, then dirt, paving with its edge, and a road; in Australia a boardwalk over the brown river. `age` says which, column by column.
    mutating func street(beat: Int, age: (Int) -> Int) {
        let look = now.place.look.ground, edge = look[2], river = now.place == .australia
        let surfaces = [(hex(0x8F9150), hex(0xA7995A)), look[0], look[1], look[3]]
        for x in 0..<width {
            let age = age(x), (main, other) = surfaces[age]
            for y in ground..<townHeight {
                // Slopes away at both ends instead of stopping dead.
                guard min(x, width - 1 - x) >= townHeight - 1 - y else { continue }
                var c = dither(x, y, (x / 23) % 2 == 0 ? 0.35 : 0.65) ? other : main
                if y == ground {
                    switch age {
                    case 1: c = mix(c, hex(0x8F9150), 0.6)
                    case 2: c = x % 3 == 0 ? edge.1 : edge.0
                    case 3: c = river ? hex(x % 4 == 0 ? 0x7A5236 : 0xB98A5E) : x % 4 == 0 ? look[1].1 : look[1].0
                    default: break
                    }
                } else if age == 3 && !river {
                    if y == ground + 2 && x % 12 < 5 { c = hex(0xC9C0B8) } // the line down the middle
                } else if age == 3 {
                    c = y == ground + 1 && x % 12 == 5 ? wood : (x + y * 7 + beat / 4) % 19 < 3 ? hex(0xBDAE84) : c
                }
                dot(x, y, y == townHeight - 1 ? dark(c, 0.7) : c)
            }
        }
    }

    /// A jacaranda: a forked trunk under a wide crown, purple in spring. Elsewhere the colours and the crown change. Far off it is an evergreen. `x` is the trunk.
    mutating func tree(_ x: Int, size: Int, far: Bool = false) {
        if far { return landmarkTree(x, size: size) }
        let look = now.place.look, rust = look.autumn[x % 2]
        let low = mix(mix(hex(0x5A6B3F), hex(rust.0), now.turned), hex(look.blossom.0), now.blossom)
        let high = mix(mix(hex(0x8FA04E), hex(rust.1), now.turned), hex(look.blossom.1), now.blossom)
        var dice = Dice(state: UInt64(x * 7 + size))
        let fork = ground - size / 2 - 1, top = ground - size * 2 - 2
        for y in fork..<ground { dot(x, y, wood) }
        for j in 1...size { // the fork, and bare twigs once the leaves are gone
            dot(x - (j * 3 + 2) / 4, fork - j, wood)
            dot(x + (j * 3 + 1) / 4, fork - j, wood)
            if j > size / 2 && now.leaves < 0.8 {
                dot(x - j / 4, fork - j, wood)
                dot(x - j - 1, fork - j + 1, wood)
                dot(x + j + 1, fork - j + 1, wood)
            }
        }
        let clumps = [-1.0, -0.4, 0.3, 0.95].map { side in
            (x: Double(x) + side * Double(size) * look.crown.wide, y: Double(top + 1 + Int.random(in: 0...2, using: &dice)) + abs(side) * 2,
             r: Double(size) * Double.random(in: 0.55...0.75, using: &dice))
        }
        for y in 0..<(ground - 4) {
            for i in (x - size * 2)...(x + size * 2) {
                let inside = clumps.contains { c in
                    let dx = Double(i) - c.x, dy = (Double(y) - c.y) * look.crown.flat
                    return (dx * dx + dy * dy).squareRoot() < c.r
                }
                guard inside, (i * 7 + y * 13 + i * y) % 20 < Int(max(now.leaves, now.blossom) * 20) else { continue }
                let v = (Double(x - i) * 0.6 + Double(top + 3 - y) * 2) / Double(size) * 0.4 + 0.5
                dot(i, y, dither(i, y, v - 0.75) ? lit(high, 0.3) : dither(i, y, v) ? high : dither(i, y, v + 0.75) ? low : dark(low, 0.6))
            }
        }
        shadow(x, width: 1, height: size)
    }

    mutating func pine(_ x: Int, _ height: Int) {
        for j in 0..<height {
            let y = ground - 1 - j, reach = j < 3 ? 0 : [2, 1, 3][j % 3] * min(height - j + 2, height) / height
            dot(x, y, mix(wood, hex(0xA99AB4), 0.35))
            for i in -reach...reach where reach > 0 || j >= height - 2 { dot(x + i, y, mix(i < 0 ? hex(0x6F8550) : hex(0x4C5F45), hex(0xA99AB4), 0.35)) }
        }
    }

    mutating func palm(_ x: Int, _ height: Int) {
        for j in 0..<height { dot(x, ground - 1 - j, j % 2 == 0 ? hex(0xB9A0A0) : hex(0x8E7078)) }
        art(x - 4, ground - height - 3, ["  gg gg  ", " gGgggGg ", "gG  G  Gg", "g   G   g"], ["g": 0x8FAE56, "G": 0x5A7A40])
        shadow(x, width: 1, height: height)
    }

    static let caveWidth = 34

    /// A bluff that drops to the street in ledges, with a long low shelter at its foot.
    mutating func cave(_ x: Int) {
        var dice = Dice(state: 5)
        for i in 0..<Canvas.caveWidth {
            let ledge = i < 2 ? 13 : i < 21 ? 17 : i < 27 ? 11 : 5, crack = (i * 5 + i / 7) % 9 == 0
            for y in (ground - ledge)..<ground {
                let v = 1 - Double(i) / 34 * 0.8 - Double(y - ground + ledge) / 17 * 0.35 + Double.random(in: -0.08...0.08, using: &dice)
                var rock = dither(x + i, y, v - 0.35) ? hex(0xE3B79A) : dither(x + i, y, v + 0.2) ? hex(0xBC8A80) : hex(0x7A5A6E)
                if crack && y > ground - ledge + 2 { rock = dark(rock, 0.45) }
                if y == ground - ledge || y == ground - ledge + 1 && i % 5 < 2 { rock = hex(i % 3 == 0 ? 0x8FAE56 : 0x5A7A40) }
                dot(x + i, y, rock)
            }
        }
        for i in 0..<16 { for y in (ground - [5, 7, 8, 8, 8, 8, 8, 7, 7, 7, 7, 6, 6, 5, 5, 3][i])..<ground { dot(x + 4 + i, y, y > ground - 3 ? mix(ink, plum, 0.5) : ink) } }
        shadow(x, width: Canvas.caveWidth, height: 6)
    }

    /// A hide slung over poles, high side to the sun.
    mutating func awning(_ x: Int) {
        let hide = hex(0xB98A5E)
        shadow(x, width: 13, height: 6)
        for (i, top) in [(1, 10), (12, 6)] { for y in (ground - top)..<ground { dot(x + i, y, wood) } }
        for i in 0..<14 {
            let y = ground - 9 + i * 4 / 13 + [0, 1, 1, 1, 0][i / 3]
            if i > 1 && i < 8 { for back in (y + 2)..<(ground - 1) { dot(x + i, back, dark(hide, i % 3 == 0 ? 0.85 : 0.7)) } }
            for j in 0..<2 { dot(x + i, y + j, j == 0 ? lit(hide, 0.45) : (i % 4 == 1 ? dark(hide, 0.5) : hide)) }
            if i > 1 && i < 12 { dot(x + i, ground - 1, i % 3 == 0 ? hex(0x9A4A3A) : dark(hide, 0.3)) } // the sleeping mat
        }
    }

    mutating func dryingRack(_ x: Int) {
        for i in 0..<10 { dot(x + i, ground - 6, wood) }
        for i in [0, 9] { for y in (ground - 5)..<ground { dot(x + i, y, wood) } }
        for i in [2, 4, 7] {
            dot(x + i, ground - 5, hex(0xCF8F78))
            dot(x + i, ground - 4, hex(0x9A4A3A))
        }
    }

    mutating func stones(_ x: Int) {
        art(x, ground - 2, [" lm ", "lmmd"], ["l": 0xCFADA1, "m": 0xA99AB4, "d": 0x5D5882])
    }

    mutating func flower(_ x: Int, _ color: Int) {
        dot(x, ground - 1, hex(0x5A7A40))
        dot(x, ground - 2, hex(color))
    }

    /// `size` runs from 0, embers, to 2, a bonfire. `x` is the middle.
    mutating func fire(_ x: Int, size: Int, beat: Int) {
        for i in -2...2 { dot(x + i, ground - 1, wood) }
        if size == 0 {
            for i in -1...1 { light(x + i, ground - 1, hex((beat / 3 + i) % 3 == 0 ? 0xF08A50 : 0xC4402F)) }
            return
        }
        let rows = size == 1 ? [1, 1, 1, 0, 0] : [2, 2, 1, 1, 0, 0]
        for (j, half) in rows.enumerated() {
            let sway = j > 1 && (beat + j) % 4 < 2 ? 1 : 0
            for i in -half...half {
                light(x + i + sway, ground - 2 - j, hex(j == 0 && i == 0 ? 0xFFFDF5 : j < 1 + size ? 0xFFE9A0 : 0xF08A50))
            }
        }
    }

    mutating func smoke(_ x: Int, _ y: Int, beat: Int) {
        for i in 0..<12 where dither(x + i / 2, y - i + beat / 2, 0.75 - Double(i) * 0.055) {
            dot(x + i / 2 + (i / 4) % 2, y - i, hex(0xDBD2D0))
        }
    }
}
