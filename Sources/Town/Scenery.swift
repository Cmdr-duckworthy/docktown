/// Things that stand still. `x` is always the left edge unless noted.
extension Canvas {
    /// Grass, then a dirt path, paving and a road. `age` says which, column by column.
    mutating func street(age: (Int) -> Int) {
        let surfaces = [(0x8F9150, 0xA7995A), (0xCFA58A, 0xB9906F), (0xA89AA8, 0x958799), (0x7C7690, 0x8A839A)]
        for x in 0..<width {
            let age = age(x), (main, other) = surfaces[age]
            for y in ground..<townHeight {
                // Slopes away at both ends instead of stopping dead.
                guard min(x, width - 1 - x) >= townHeight - 1 - y else { continue }
                let c = age == 3 && y > ground ? hex(0x4E4A66) : dither(x, y, (x / 23) % 2 == 0 ? 0.35 : 0.65) ? hex(other) : hex(main)
                dot(x, y, y == townHeight - 1 ? dark(c, 0.7) : age == 1 && y == ground ? mix(c, hex(0x8F9150), 0.6) : c)
            }
        }
    }

    /// `x` is the trunk.
    mutating func tree(_ x: Int, size: Int, far: Bool = false) {
        let rust = [(0x9A4A3A, 0xD9713C), (0xA8683C, 0xF0B850)][x % 2]
        let low = mix(hex(0x5A6B3F), hex(rust.0), now.turned)
        let high = mix(mix(hex(0x8FA04E), hex(rust.1), now.turned), hex(0xF2BCC6), now.blossom * 0.9)
        var dice = Dice(state: UInt64(x * 7 + size))
        let top = ground - 4 - size * 2 + size / 2
        for y in (ground - size - 1)..<ground { dot(x, y, wood) }
        if now.leaves < 0.8 { // bare branches
            for j in 1...max(2, size - 1) {
                dot(x - (j + 1) / 2, ground - size - j, wood)
                dot(x + (j + 1) / 2, ground - size - 1 - j, wood)
                if j < 3 { dot(x, ground - size - 1 - j, wood) }
            }
        }
        let clumps = (0..<4).map { _ in
            (x: Double(x + Int.random(in: -size / 2...size / 2, using: &dice)),
             y: Double(top + size / 2 + Int.random(in: -1...2, using: &dice)),
             r: Double(size) * Double.random(in: 0.5...0.75, using: &dice))
        }
        for y in 0..<(ground - 2) {
            for i in (x - size - 3)...(x + size + 3) {
                let inside = clumps.contains { c in
                    let dx = Double(i) - c.x, dy = (Double(y) - c.y) * 1.15
                    return (dx * dx + dy * dy).squareRoot() < c.r
                }
                guard inside, (i * 7 + y * 13 + i * y) % 20 < Int(now.leaves * 20) else { continue }
                let v = (Double(x - i) + Double(top + size - y) * 1.3) / Double(size) * 0.4 + 0.42
                let leaf = dither(i, y, v - 0.75) ? lit(high, 0.3) : dither(i, y, v) ? high
                    : dither(i, y, v + 0.75) ? low : dark(low, 0.6)
                dot(i, y, far ? mix(leaf, hex(0xA99AB4), 0.35) : leaf)
            }
        }
        shadow(x, width: 1, height: size)
    }

    static let caveWidth = 34
    static func caveRoof(_ i: Int) -> Int { // how high the rock is, i pixels in
        let u = (Double(i) - 14.3) / 18.7
        return Int(max(0, 1 - u * u).squareRoot() * 17)
    }

    mutating func cave(_ x: Int) {
        var dice = Dice(state: 5)
        for i in 0..<Canvas.caveWidth {
            let height = max(1, Canvas.caveRoof(i) + [0, 0, 1].randomElement(using: &dice)!)
            for y in (ground - height)..<ground {
                let depth = Double(y - (ground - height)) / 17
                let v = 0.95 - Double(i) / 34 * 0.9 - depth * 0.25 + Double((i * 7 + y * 3) % 5 - 2) * 0.05
                var rock = dither(x + i, y, v - 0.35) ? hex(0xCFADA1) : dither(x + i, y, v + 0.15) ? hex(0xA99AB4) : hex(0x5D5882)
                if y == ground - height && i < 24 { rock = hex(0x7D8A4A) } // moss on the sunny side
                dot(x + i, y, rock)
            }
        }
        for i in 0..<10 {
            let u = (Double(i) - 4.5) / 5.5
            for y in (ground - Int((1 - u * u).squareRoot() * 9))..<ground { dot(x + 9 + i, y, ink) }
        }
        shadow(x, width: Canvas.caveWidth, height: 12)
    }

    mutating func tent(_ x: Int) {
        let hide = hex(0xB98A5E)
        shadow(x, width: 11, height: 8)
        for j in 0..<8 {
            let half = j * 5 / 7
            for i in -half...half {
                dot(x + 5 + i, ground - 8 + j, i * 4 < -j ? lit(hide) : i * 4 < j + 4 ? hide : dark(hide))
            }
        }
        for d in [-1, 1] {
            dot(x + 5 + d, ground - 9, wood)
            dot(x + 5 + 2 * d, ground - 10, wood)
        }
        for j in 0..<4 { dot(x + 5, ground - 1 - j, ink) }
        dot(x + 6, ground - 1, ink)
        dot(x + 6, ground - 2, ink)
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
