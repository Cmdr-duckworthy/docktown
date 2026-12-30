struct Look {
    var wear: Color, skin: Color, hair: Color
    var kid = false, long = false, flower = false, spear = false
}

enum Pose { case stand, stride, sit }

/// Things that move.
extension Canvas {
    /// Big head, little body: 3 wide, 6 tall (kids 4). `x` is the left edge, `face` is 1 for right and -1 for left.
    mutating func person(_ x: Int, _ look: Look, face: Int, pose: Pose) {
        let sitting = pose == .sit, body = look.kid ? 2 : 3
        let y = ground - (look.kid ? 4 : 6) + (sitting && !look.kid ? 1 : 0)
        func at(_ i: Int, _ j: Int) -> (Int, Int) { (x + (face > 0 ? i : 2 - i), y + j) } // i counts from the back of the head
        func put(_ canvas: inout Canvas, _ i: Int, _ j: Int, _ c: Color) { let p = at(i, j); canvas.dot(p.0, p.1, c) }

        for i in 1...3 { shade(x + i, ground, 0.4) }
        for i in 0..<3 { put(&self, i, 0, lit(look.hair, i == 0 ? 0.05 : 0.2)) }
        put(&self, 0, 1, look.hair)
        put(&self, 1, 1, look.skin)
        put(&self, 2, 1, ink)
        if !look.kid {
            put(&self, 0, 2, look.long ? look.hair : dark(look.skin, 0.15))
            put(&self, 1, 2, look.skin)
            put(&self, 2, 2, mix(look.skin, hex(0xE8607A), 0.45))
        }
        if look.long { for j in 1...3 { put(&self, -1, j, j == 3 ? dark(look.hair, 0.3) : look.hair) } }
        if look.flower { put(&self, 0, 0, hex(0xE8607A)) }
        let rows = look.kid || sitting ? 1 : 2
        for j in 0..<rows {
            put(&self, 0, body + j, dark(look.wear, 0.3))
            put(&self, 1, body + j, look.wear)
        }
        if look.long && !sitting {
            put(&self, 2, body + 1, lit(look.wear, 0.2))
            put(&self, -1, body + 1, dark(look.wear, 0.3))
        }
        if sitting { // legs stretched out towards the fire
            put(&self, 2, body, lit(look.wear, 0.15))
            put(&self, 1, body + 1, hex(0x7A5236))
            put(&self, 2, body + 1, look.skin)
        } else {
            for i in pose == .stride ? [-1, 2] : [0, 1] { put(&self, i, body + rows, i < 1 ? dark(look.skin, 0.5) : dark(look.skin, 0.25)) }
        }
        if !sitting { put(&self, 2, body, look.skin) }
        if look.spear && !sitting {
            for j in -3...4 { put(&self, 3, j, j == -3 ? hex(0xDBD2D0) : wood) }
        }
    }

    mutating func heart(_ x: Int, _ y: Int, big: Bool) {
        art(x, y, big ? ["wp pp", "ppppp", " ppd ", "  d  "] : ["p p", "ppp", " p "],
            ["p": 0xE8607A, "w": 0xFFC4D2, "d": 0xB83E5E], glow: true)
    }

    /// `y` is the row it stands on.
    mutating func kitten(_ x: Int, _ y: Int, _ fur: Int, face: Int, asleep: Bool, beat: Int) {
        let rows = asleep ? ["o o  ", "oooo ", "woood"] : beat % 4 < 2 ? ["o o  ", "kok d", "wooo "] : ["o o d", "kok d", "wooo "]
        art(x, y - 2, rows, ["o": fur, "d": fur, "k": 0x33283F, "w": 0xF9F4F3], flip: face > 0)
    }

    mutating func butterfly(_ x: Int, _ y: Int, beat: Int) {
        for i in [0, 2] { dot(x + i, y - beat / 2 % 2, hex(0xF0B850)) }
        dot(x + 1, y, ink)
    }

    /// A white ibis, head up or going through the crumbs.
    mutating func ibis(_ x: Int, face: Int, beat: Int) {
        let legs = beat % 10 < 5 ? "  r r   " : "   r    "
        art(x, ground - 7, beat / 12 % 3 == 0 ? ["        ", "        ", " wwww   ", "kwwwwkk ", "  www  k", legs, "  r r  k"]
            : ["    kk  ", "    k kk", "    k  k", " wwww   ", "kwwww   ", legs, "  r r   "], ["w": 0xF9F4F3, "k": 0x33283F, "r": 0x9A5A5A], flip: face < 0)
    }

    enum CatPose { case nap, sit, walk }

    /// `y` is the row the cat rests on.
    mutating func cat(_ x: Int, _ y: Int, _ pose: CatPose, face: Int, beat: Int) {
        let fur: [Character: Int] = ["o": 0xE0903C, "d": 0xB0622C, "w": 0xF9F4F3, "k": 0x33283F, "n": 0xE8607A]
        switch pose {
        case .nap:
            art(x, y - 3, ["     o o ", " oodoodoo", "doooookok", "dwooowono"], fur, flip: face < 0)
            for i in 0..<2 { // little z's drift off
                let age = (beat / 4 + i * 5) % 10
                guard age < 7 else { continue }
                art(x + (face > 0 ? 9 + age / 2 : -3 - age / 2), y - 5 - age, age > 2 ? ["zzzz", "  z ", " z  ", "zzzz"] : ["zz"], ["z": 0xF4F1E4], glow: true)
            }
        case .sit:
            art(x, y - 4, ["o  o  ", beat % 12 < 6 ? "oooo d" : "oooo  ", "koko o", "wnwo o", " woooo"], fur, flip: face > 0)
        case .walk:
            let legs = beat % 4 < 2 ? " o o  o o" : "  oo  oo "
            art(x, y - 4, ["d    o o ", "d   ooooo", "oooodokok", " ooooowno", legs], fur, flip: face < 0)
        }
    }
}
