/// The town is painted into a small picture where 1 art pixel is 1 point on screen.
/// Colours and light follow Pixel Jet: a low warm sun from the left, plum shadows, ordered dithering.
public let townHeight = 36
let ground = 32 // the first row of the ground; everything stands on the row above

typealias Color = SIMD3<Double>

func hex(_ value: Int) -> Color {
    Color(Double(value >> 16 & 255), Double(value >> 8 & 255), Double(value & 255))
}
func mix(_ a: Color, _ b: Color, _ t: Double) -> Color { a + (b - a) * t }

let ink = hex(0x33283F), plum = hex(0x4A3B53), sunlight = hex(0xFFE0A8), wood = hex(0x5B393F)
func lit(_ c: Color, _ t: Double = 0.35) -> Color { mix(c, sunlight, t) }
func dark(_ c: Color, _ t: Double = 0.55) -> Color { mix(c, plum, t) }

private let bayer: [[Double]] = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
func dither(_ x: Int, _ y: Int, _ amount: Double) -> Bool { (bayer[y & 3][x & 3] + 0.5) / 16 < amount }

/// Repeatable random numbers, so the scenery is the same every time it is drawn.
struct Dice: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

struct Canvas {
    let width: Int
    let now: Moment
    private var colors: [Color]
    private var filled: [Bool]
    private var glowing: [Bool] // lights keep their colour at night

    init(width: Int, now: Moment) {
        self.width = width
        self.now = now
        colors = Array(repeating: .zero, count: width * townHeight)
        filled = Array(repeating: false, count: width * townHeight)
        glowing = filled
    }

    private func index(_ x: Int, _ y: Int) -> Int? {
        x >= 0 && x < width && y >= 0 && y < townHeight ? y * width + x : nil
    }

    func isEmpty(_ x: Int, _ y: Int) -> Bool { index(x, y).map { !filled[$0] } ?? false }

    mutating func dot(_ x: Int, _ y: Int, _ color: Color) {
        guard let i = index(x, y) else { return }
        colors[i] = color
        filled[i] = true
        glowing[i] = false
    }

    mutating func light(_ x: Int, _ y: Int, _ color: Color) {
        guard let i = index(x, y) else { return }
        dot(x, y, color)
        glowing[i] = true
    }

    /// Darkens what is already there; leaves empty air alone.
    mutating func shade(_ x: Int, _ y: Int, _ amount: Double) {
        guard let i = index(x, y), filled[i] else { return }
        colors[i] = mix(colors[i], plum, amount)
    }

    /// Snow lies on whatever faces the sky, a little more each week.
    mutating func settle(_ snow: Double) {
        guard snow > 0 else { return }
        for x in 0..<width {
            guard let top = (0..<ground).first(where: { filled[$0 * width + x] }) ?? Optional(ground) else { continue }
            for depth in 0..<2 where top + depth <= ground && filled[(top + depth) * width + x] && dither(x, depth, snow * 1.2 - Double(depth) * 0.6) {
                dot(x, top + depth, hex(depth == 0 ? 0xF9F4F3 : 0xCBD5DB))
            }
            for y in ground..<(ground + 2) where filled[y * width + x] && dither(x, y, snow * 1.1 - Double(y - ground) * 0.5) {
                dot(x, y, hex(y == ground ? 0xF9F4F3 : 0xDBE8EE))
            }
        }
    }

    /// Draws rows of letters, one letter per pixel; letters missing from the palette stay clear.
    mutating func art(_ x: Int, _ y: Int, _ rows: [String], _ palette: [Character: Int], flip: Bool = false, glow: Bool = false) {
        for (j, row) in rows.enumerated() {
            for (i, letter) in (flip ? Array(row.reversed()) : Array(row)).enumerated() {
                guard let value = palette[letter] else { continue }
                if glow { light(x + i, y + j, hex(value)) } else { dot(x + i, y + j, hex(value)) }
            }
        }
    }

    /// The sun is low on the left, so shadows fall to the right.
    mutating func shadow(_ x: Int, width: Int, height: Int) {
        for i in 0..<width { shade(x + i, ground, 0.45) }
        for i in 0..<min(height, 16) where dither(x + width + i, ground, 1 - Double(i) / 18) {
            shade(x + width + i, ground, 0.55)
        }
    }

    /// Cools everything but the lights. Each hearth keeps its surroundings warm out to its reach.
    mutating func grade(night: Double, hearths: [(x: Int, reach: Double)]) {
        guard night > 0 else { return }
        let blue = hex(0x202F5B), ember = hex(0xF0A050)
        for i in colors.indices where filled[i] && !glowing[i] {
            let away = hearths.reduce(1) { min($0, abs(Double(i % width - $1.x)) / $1.reach) }
            let n = night * away
            let warm = mix(colors[i], ember, (1 - away) * 0.18 * night)
            let pale = (warm.x + warm.y + warm.z) / 765 // snow and white walls catch the moon
            colors[i] = mix(warm * (1 - 0.5 * n * (1 - 0.4 * pale)), blue, 0.38 * n)
        }
    }

    /// Premultiplied RGBA, with a breath of `tint` in the air behind the town that fades out before the top.
    func pixels(tint: Color, strength: Double) -> [UInt8] {
        var out = [UInt8](repeating: 0, count: width * townHeight * 4)
        for y in 0..<townHeight {
            for x in 0..<width {
                let i = y * width + x
                var color = tint, alpha = 1.0
                if filled[i] {
                    color = colors[i]
                } else {
                    let rise = max(0, Double(y) - Double(townHeight) * 0.3) / (Double(townHeight) * 0.7)
                    let v = rise * min(1, Double(x) / 14, Double(width - 1 - x) / 14) * 4
                    alpha = strength * (v.rounded(.down) + (dither(x, y, v - v.rounded(.down)) ? 1 : 0)) / 4
                    // The ground tapers off at both ends, so the air does too.
                    if y >= ground { alpha = 0 }
                }
                for c in 0..<3 { out[i * 4 + c] = UInt8(min(255, max(0, color[c] * alpha))) }
                out[i * 4 + 3] = UInt8(alpha * 255)
            }
        }
        return out
    }
}
