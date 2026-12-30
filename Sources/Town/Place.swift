/// Where the Mac is, going by its time zone. The town is built the way people build there.
public enum Place: String, CaseIterable {
    case australia = "Australia", europe = "Europe", northAmerica = "North America", latinAmerica = "Latin America"
    case eastAsia = "East Asia", southAsia = "South Asia", africa = "Africa and the Middle East"

    // shortcut: seven looks for the whole world, split one when somebody lives there
    public init(zone: String) {
        func among(_ names: String) -> Bool { names.split(separator: " ").contains { zone.contains("/" + $0) } }
        switch zone.prefix(while: { $0 != "/" }) {
        case "Europe", "Arctic": self = .europe
        case "Atlantic": self = among("Bermuda") ? .northAmerica : among("Cape_Verde St_Helena") ? .africa : .europe
        case "US", "Canada": self = .northAmerica
        case "America":
            self = among("New_York Detroit Chicago Denver Phoenix Los_Angeles Anchorage Juneau Sitka Nome Adak Metlakatla Yakutat Indiana Kentucky Boise Menominee North_Dakota "
                + "Toronto Vancouver Edmonton Winnipeg Halifax Regina St_Johns Moncton Montreal Glace_Bay Goose_Bay Whitehorse Dawson Yellowknife Iqaluit Inuvik Rankin_Inlet "
                + "Resolute Cambridge_Bay Swift_Current Creston Fort_Nelson Thunder_Bay Nipigon Rainy_River Atikokan Blanc-Sablon") ? .northAmerica : .latinAmerica
        case "Africa": self = .africa
        case "Indian": self = among("Maldives Chagos") ? .southAsia : among("Christmas Cocos") ? .australia : .africa
        case "Asia":
            self = among("Kolkata Calcutta Karachi Dhaka Dacca Colombo Kathmandu Katmandu Thimphu Thimbu") ? .southAsia
                : among("Dubai Riyadh Qatar Kuwait Bahrain Baghdad Tehran Muscat Aden Amman Beirut Damascus Jerusalem Tel_Aviv Gaza Hebron Kabul") ? .africa
                : among("Istanbul Nicosia Famagusta Tbilisi Yerevan Baku") ? .europe : .eastAsia
        case "Pacific": self = among("Honolulu") ? .northAmerica : among("Easter Galapagos") ? .latinAmerica : .australia
        default: self = .australia
        }
    }

    /// Whatever hangs around the stall.
    var animal: String {
        switch self {
        case .australia: return "an ibis"
        case .europe: return "a pigeon"
        case .northAmerica: return "a squirrel"
        case .latinAmerica: return "the street dog"
        case .eastAsia: return "a crow"
        case .southAsia: return "a cow"
        case .africa: return "a goat"
        }
    }
    var animalFlies: Bool { [.australia, .europe, .eastAsia].contains(self) }

    var look: Style { Place.styles[self]! }

    static func check() {
        for (zone, place) in [("Australia/Brisbane", Place.australia), ("Pacific/Auckland", .australia), ("Europe/Paris", .europe), ("Asia/Istanbul", .europe), ("America/New_York", .northAmerica),
                              ("America/Indiana/Knox", .northAmerica), ("Pacific/Honolulu", .northAmerica), ("America/Mexico_City", .latinAmerica), ("America/Sao_Paulo", .latinAmerica),
                              ("America/Argentina/Buenos_Aires", .latinAmerica), ("Asia/Tokyo", .eastAsia), ("Asia/Singapore", .eastAsia), ("Asia/Kolkata", .southAsia), ("Asia/Dubai", .africa), ("Africa/Cairo", .africa), ("GMT", .australia)] {
            precondition(Place(zone: zone) == place, zone)
        }
    }

    /// A small drawing: rows of letters and what the letters mean. "f" is fire, "l" a lamp and "k" a window, unless it has a colour here.
    struct Sprite {
        var rows: [String], colors: [Character: Int]
    }

    struct Style {
        var walls: [Color], roofs: [Color]
        /// The village road, the town's paving and its edge, two shades each, and the city street.
        var ground: [(Color, Color)]
        var shed: (wall: Color, roof: Color, store: Color, tall: Int)
        var blossom: (Int, Int), autumn: [(Int, Int)]
        var crown: (wide: Double, flat: Double)
        var crop: Sprite, stall: Sprite, ride: Sprite, animal: [Sprite]
    }

    private static func style(walls: [Int], roofs: [Int], ground: [(Int, Int)], shed: (Int, Int, Int, Int), blossom: (Int, Int), autumn: [(Int, Int)], crown: (Double, Double),
                              crop: Sprite, stall: Sprite, ride: Sprite, animal: [Sprite]) -> Style {
        Style(walls: walls.map(hex), roofs: roofs.map(hex), ground: ground.map { (hex($0.0), hex($0.1)) }, shed: (hex(shed.0), hex(shed.1), hex(shed.2), shed.3),
              blossom: blossom, autumn: autumn, crown: crown, crop: crop, stall: stall, ride: ride, animal: animal)
    }

    private static let rust = [(0x9A4A3A, 0xD9713C), (0xA8683C, 0xF0B850)], asphalt = (0x5A566E, 0x524E66)

    static let styles: [Place: Style] = [
        .australia: style(
            walls: [0xE9C49B, 0xDBD2D0, 0xB39CA5, 0xCF8F78, 0x9EB6BC, 0xCEB084, 0xF3E4CF], roofs: [0x9A4A3A, 0xA9A8AE, 0x5F5562, 0xB5653F, 0x5E7A66],
            ground: [(0xC98A68, 0xB5735A), (0xBDB0A8, 0xAA9C98), (0x7D9A5A, 0x8F9150), (0x84775C, 0x75694F)], shed: (0xA97F5C, 0xA9A8AE, 0xA9A8AE, 0),
            blossom: (0x6E5BA8, 0xA993E0), autumn: rust, crown: (1, 1.15),
            crop: Sprite(rows: [" g ", "gGg", " y ", "gog", "GGG"], colors: ["g": 0x8FAE56, "G": 0x5A7A40, "y": 0xF0B850, "o": 0xD98A3C]),
            stall: Sprite(rows: [" oo oo   ", "sssssssdd", "bbbBbbbDD", "bBbfffbDD", "bbbbBbbDD"], colors: ["o": 0x9A4A3A, "s": 0xDBD2D0, "d": 0x7C7690, "b": 0xB87460, "B": 0x8A4A44, "D": 0x8E5A50]),
            ride: Sprite(rows: ["     wwwwwwwwwwww    ", "wwwwwkkwkkwkkwkkww   ", " bbbbbbbbbbbbbbbbbbb ", "  wwwwyywwwwwwwwwww  "], colors: ["w": 0xF9F4F3, "b": 0x4D7792, "y": 0xF0B850]),
            animal: [Sprite(rows: ["    kk  ", "    k kk", "    k  k", " wwww   ", "kwwww   ", "  r r   ", "  r r   "], colors: ["w": 0xF9F4F3, "k": 0x33283F, "r": 0x9A5A5A]), // an ibis
                     Sprite(rows: [" wwww   ", "kwwwwkk ", "  www  k", "  r r   ", "  r r  k"], colors: ["w": 0xF9F4F3, "k": 0x33283F, "r": 0x9A5A5A])]),
        .europe: style(
            walls: [0xF0DCB4, 0xE3DDD6, 0xC9A7A0, 0xD98F6C, 0xA9BDB4, 0xD9B870, 0xF6EBDD], roofs: [0xA8483A, 0x6A6478, 0x5A5468, 0xB5653F, 0x7A4A44],
            ground: [(0xA99A78, 0x97886A), (0xA39CA6, 0x8E8794), (0xB9B0B4, 0x7E7788), asphalt], shed: (0xA8A0A0, 0x8A5A3C, 0x7A5236, 0),
            blossom: (0xC9A9A4, 0xF6E6DC), autumn: rust, crown: (0.55, 0.95),
            crop: Sprite(rows: ["GgG", "gpg", "pgp", " b ", " b "], colors: ["g": 0x8FAE56, "G": 0x5A7A40, "p": 0x7A4A78, "b": 0x5B393F]),
            stall: Sprite(rows: ["  k      ", "  kbobob ", "  kkkkkkk", " rrrrrrrr", " rrfffrrr", " rrrrrrrr", "  k    k "], colors: ["k": 0x33283F, "b": 0x8A5A3C, "o": 0xCF8F78, "r": 0x9A2C34]), // roast chestnuts
            ride: Sprite(rows: ["      K          K         ", " cccccccccccc ccccccccccc ", "cckkckkckkckcrckkckkckkckcc", "rrrrrrrrrrrrkkrrrrrrrrrrrrr", "  kk     kk    kk     kk  "], colors: ["c": 0xF3E4CF, "r": 0xB8403A, "K": 0x33283F]),
            animal: [Sprite(rows: [" pp   pp  ", " pgg  pgg ", "  ggd  ggd", "  r    r  "], colors: ["p": 0x6A6478, "g": 0xA9A8B8, "d": 0x5F5562, "r": 0xE8607A]), // pigeons
                     Sprite(rows: [" pp       ", " pgg  ggd ", "  ggd pggd", "  r   pr  "], colors: ["p": 0x6A6478, "g": 0xA9A8B8, "d": 0x5F5562, "r": 0xE8607A])]),
        .northAmerica: style(
            walls: [0xE8DCC0, 0xF1ECE6, 0xA8604C, 0xB87058, 0x9AB0C4, 0xC9A878, 0xF6F0E6], roofs: [0x9A4238, 0x5F5A66, 0x4E4A58, 0x7A5A4C, 0x5A6A64],
            ground: [(0xB9A078, 0xA68E6A), (0xC2BCBA, 0xB0A9AA), (0x7D9A5A, 0x8FAE56), asphalt], shed: (0xA83C34, 0x5F5A66, 0xC9C6CC, 5),
            blossom: (0xD98AA0, 0xF8D6DC), autumn: [(0x9A2C34, 0xE0502F), (0xB5653F, 0xF09A3C)], crown: (0.65, 0.95),
            crop: Sprite(rows: [" y ", "gyg", " g ", "gGg", " G ", "gGg", " G "], colors: ["g": 0x8FAE56, "G": 0x5A7A40, "y": 0xF0C860]),
            stall: Sprite(rows: ["  yyrryy ", " yyyrryyy", "     k   ", "     k   ", " sosososs", " ssssssss", " rrfffrrr", " ssssssss", "  kk  kk "], colors: ["y": 0xF0C04A, "r": 0xD9482F, "k": 0x33283F, "s": 0xDBD2D0, "o": 0xB5653F]), // hot dogs
            ride: Sprite(rows: [" yyyyyyyyyyyyyyyy    ", " ykkykkykkykkykky    ", " yyyyyyyyyyyyyyyyyyy ", " yKKKKKKKKKKKKKKyyyyl", " yyyyyyyyyyyyyyyyyyy ", "   KK         KK     "], colors: ["y": 0xF0B030, "K": 0x33283F]), // the school bus
            animal: [Sprite(rows: [" dd     ", "dddd oo ", " dd  oko", "  d ooo ", "   ooow ", "   oo o "], colors: ["o": 0x8E7468, "d": 0xA9958A, "k": 0x33283F, "w": 0xF4F1E4]), // a squirrel
                     Sprite(rows: ["  dd    ", " dddd   ", "  dd oo ", "   dooko", "   ooow "], colors: ["o": 0x8E7468, "d": 0xA9958A, "k": 0x33283F, "w": 0xF4F1E4])]),
        .latinAmerica: style(
            walls: [0xF0B850, 0xF4E9DA, 0xD97A8C, 0xE0704A, 0x5FA8B0, 0xE8A23C, 0xF6E3D0], roofs: [0xB0503A, 0x4D7792, 0x7A4A78, 0xC4683E, 0x3F8A7A],
            ground: [(0xC99A70, 0xB98860), (0xC9A89A, 0xB4928A), (0xD9BCA8, 0xA87A6E), asphalt], shed: (0xC98F5E, 0xB0503A, 0x3A3444, 0),
            blossom: (0x6E5BA8, 0xA993E0), autumn: rust, crown: (0.9, 1.1),
            crop: Sprite(rows: ["g g g", "gGgGg", " GgG ", "GGgGG"], colors: ["g": 0x8FB8A0, "G": 0x5A8A7A]), // agave
            stall: Sprite(rows: ["rwrwrwrwr", "k   k   k", "k  ooo  k", "k  oOo  k", "k   Of  k", "tttttttttt", "ppppffppp", "ppppppppp"], colors: ["r": 0xD9482F, "w": 0xF4F1E4, "k": 0x5B393F, "o": 0xE0703A, "O": 0xB84A2C, "t": 0xDBD2D0, "p": 0x3F8A7A]), // al pastor
            ride: Sprite(rows: ["   rryyrryyrry      ", " tttttttttttttttttt ", " tkktkktkktkktkktkk ", " wwwwwwwwwwwwwwwwwwl", " tttttttttttttttttt ", "   KK        KK     "], colors: ["r": 0xD9482F, "y": 0xF0B850, "t": 0x3F8AA0, "w": 0xF4F1E4, "K": 0x33283F]), // a bus with luggage on top
            animal: [Sprite(rows: ["     oo ", "d    oko", " oooooo ", " ooooo  ", " o   o  "], colors: ["o": 0xC99A64, "d": 0xC99A64, "k": 0x33283F]), // the street's dog
                     Sprite(rows: [" d      ", " oooo   ", " ooooooo", " o  o ok"], colors: ["o": 0xC99A64, "d": 0xC99A64, "k": 0x33283F])]),
        .eastAsia: style(
            walls: [0xEFE6D8, 0xE3DDD6, 0xA98A84, 0xC9A08A, 0xA9BCC0, 0xD0B890, 0xF6F0E6], roofs: [0x9A4A44, 0x5A6478, 0x4A5064, 0x6A5A5A, 0x4E6A6A],
            ground: [(0xA8A07C, 0x98906E), (0xB4B0B8, 0xA29EA8), (0xD0CCD0, 0x9A96A2), asphalt], shed: (0x8A6A54, 0xC0A060, 0x8FA04E, 0),
            blossom: (0xD98AA4, 0xF8CAD4), autumn: [(0xB58A2C, 0xF6CC4A), (0x9A2C34, 0xE0583A)], crown: (0.8, 1.1),
            crop: Sprite(rows: ["g g g", "ggggg", "bGbGb"], colors: ["g": 0xA4C25A, "G": 0x6F8F45, "b": 0x9EC4D8]), // rice, standing in water
            stall: Sprite(rows: [" ttttttttt ", "ttttttttttt", " rwrrwrrwr ", " k       k ", " kwbwfffwkl", " ooooooooo ", " ooooooooo ", "  kk   kk  "], colors: ["t": 0x5A6478, "r": 0xB8302C, "w": 0xF4F1E4, "k": 0x5B393F, "b": 0x4D7792, "o": 0xA8683C]), // noodles
            ride: Sprite(rows: [" sssssssssssssssssssssssss ", "sskkskkssskkskkssskkskksks ", "sgggggggggggggggggggggggggl", "sssssssssssssssssssssssssss", " KK KK             KK KK   "], colors: ["s": 0xD5D5DC, "g": 0x5FA35A, "K": 0x33283F]), // a commuter train
            animal: [Sprite(rows: ["    kk  ", "    kkyy", " kkkkk  ", "kkkkk   ", "  y y   "], colors: ["k": 0x3A3448, "y": 0x8E8494]), // a crow, going through the rubbish
                     Sprite(rows: ["kk      ", " kkkk   ", "  kkkkk ", "  y y yy"], colors: ["k": 0x3A3448, "y": 0x8E8494])]),
        .southAsia: style(
            walls: [0xF2CFA0, 0xF1E4D4, 0xD9A0A8, 0xE09A70, 0x8FC0B4, 0xE8C060, 0xF6E0C8], roofs: [0xB0483A, 0x4D7F92, 0x7A5A8A, 0xC4683E, 0x5A8A66],
            ground: [(0xC9A074, 0xB88E64), (0xC4B09A, 0xB09C8A), (0xD0BC9C, 0x9A8674), asphalt], shed: (0xB06A4C, 0xA9A8AE, 0xD0A850, 0),
            blossom: (0xB8402F, 0xF07A3C), autumn: rust, crown: (0.95, 1.2),
            crop: Sprite(rows: ["o o o", "ooyoo", "gogog", "GgGgG"], colors: ["o": 0xF08A2C, "y": 0xF6B83C, "g": 0x7D9A5A, "G": 0x5A7A40]), // marigolds
            stall: Sprite(rows: ["bbbbbbbbbbb", " byybbyybb ", " k  s    k ", " k sss   k ", " k sssgggk ", " kwwfffwwk ", " wwwwwwwww ", " w       w "], colors: ["b": 0x4D7792, "y": 0xF0B850, "k": 0x5B393F, "s": 0xC9C6CC, "g": 0xD9A06A, "w": 0xA8683C]), // chai
            ride: Sprite(rows: ["  yyyyyy  ", " yy  kkk  ", " ggggggkg ", " ggyggggggl", "  KK   KK "], colors: ["y": 0xF0B830, "g": 0x3F7A54, "K": 0x33283F]), // an auto-rickshaw
            animal: [Sprite(rows: ["         k k", "        wwww", " wwwwwwwwwkw", "dwwwtwwwwwpp", "d wwwwwwww  ", "  w w  w w  ", "  w w  w w  "], colors: ["w": 0xF1E8DC, "t": 0xD9C8B4, "k": 0x33283F, "d": 0xC9B49C, "p": 0xD9A0A8]), // a cow with nowhere to be
                     Sprite(rows: [" wwwwwww    ", "dwwwtwwwk k ", "d wwwwwwwww ", "  w w  wwkw ", "  w w  w pp "], colors: ["w": 0xF1E8DC, "t": 0xD9C8B4, "k": 0x33283F, "d": 0xC9B49C, "p": 0xD9A0A8])]),
        .africa: style(
            walls: [0xE0B684, 0xF0E0C4, 0xC98F70, 0xD49A68, 0xC0B8A4, 0xD9A860, 0xF3E6CE], roofs: [0xA8503A, 0x5A8A92, 0x8A5A44, 0xC0784A, 0x4F7F70],
            ground: [(0xD9B07A, 0xC99E6A), (0xCDB494, 0xBBA284), (0xDCC4A0, 0xA88E74), asphalt], shed: (0xC08A5C, 0xD9BE90, 0xB5653F, 0),
            blossom: (0xB08A2C, 0xF0D04A), autumn: rust, crown: (1.15, 1.7),
            crop: Sprite(rows: [" r ", "ror", " g ", "gGg", " G ", " Gg"], colors: ["r": 0xA84A34, "o": 0xD0703C, "g": 0x9AA850, "G": 0x6F7F40]), // sorghum
            stall: Sprite(rows: [" rrrrrrrrr ", "rrrwrrrwrrr", " k       k ", " k  s    k ", " kossososk ", " kkkfffkkk ", "   k   k   "], colors: ["r": 0xC0503A, "w": 0xF0E0C4, "k": 0x5B393F, "s": 0xD9A06A, "o": 0x9A4A3A]), // skewers and tea
            ride: Sprite(rows: ["  wwwwwwwwwwwww  ", " wkkwkkwkkwkkkw  ", " wwwwwwwwwwwwwwww", " yyyyyyyyyyyyyyyl", "   KK      KK    "], colors: ["w": 0xF4F1E4, "y": 0xF0B030, "K": 0x33283F]), // a shared minibus
            animal: [Sprite(rows: ["     kk ", "    bbb ", "    bbkw", "bbbbbb w", " bwwbb  ", " b  b   ", " b  b   "], colors: ["b": 0x8A5A3C, "w": 0xF0E0C4, "k": 0x33283F]), // a goat
                     Sprite(rows: ["b       ", " bbbbb  ", " bwwbbk ", " b  bbbb", " b  b wk"], colors: ["b": 0x8A5A3C, "w": 0xF0E0C4, "k": 0x33283F])]),
    ]
}

/// How they build outside Australia. All keep the same heights, so the cat can nap on any of them.
extension Canvas {
    /// Half-timbered in Europe, clapboard with a porch in North America, tiled eaves in East Asia.
    mutating func pitchedHouse(_ x: Int, _ w: Int, _ h: Int, _ c: Color, _ roof: Color, on: Double) {
        var dice = Dice(state: UInt64(x))
        let place = now.place, beam = hex(place == .eastAsia ? 0x6A4A44 : 0x7A5548), door = x + w / 2, trim = hex(0xF9F4F3)
        shadow(x, width: w, height: h + 4)
        wall(x, w, h, c)
        if place == .northAmerica { for y in stride(from: ground - h + 1, to: ground, by: 2) { for i in 1..<(w - 2) { dot(x + i, y, dark(c, 0.16)) } } }
        for i in stride(from: 2, to: w - 2, by: 3) {
            let on = Double.random(in: 0..<1, using: &dice) < on
            for y in 2...3 { window(x + i, ground - h + y, on) }
            if place == .europe { dot(x + i, ground - h + 4, hex(i % 2 == 0 ? 0xD9482F : 0x5A7A40)) } // window boxes
        }
        switch place {
        case .europe:
            for i in 0..<w {
                dot(x + i, ground - 4, beam)
                if i % 4 == 0 { for y in (ground - h + 1)..<ground { dot(x + i, y, beam) } }
            }
        case .northAmerica:
            for i in -1...w { dot(x + i, ground - 5, i % 2 == 0 ? lit(roof, 0.3) : roof) }
            for i in 0..<w { dot(x + i, ground - 1, i % 2 == 0 ? trim : dark(trim, 0.3)) }
            for i in stride(from: 0, to: w, by: 7) { for y in (ground - 4)..<ground { dot(x + i, y, trim) } }
        default:
            for i in 0..<w { for y in (ground - 4)..<ground { dot(x + i, y, i % 2 == 0 ? beam : y == ground - 4 ? beam : lit(beam, 0.25)) } }
        }
        for y in (ground - 3)..<ground { for i in 0...1 { dot(door + i, y, i == 0 ? wood : dark(wood)) } }
        for i in 0..<w { dot(x + i, ground - h, dark(c, 0.75)) }
        for j in 0..<4 {
            let out = place == .eastAsia ? [0, 0, 1, 3][j] : j
            for i in (2 - out)..<(w - 2 + out) {
                let tile = j == 0 ? lit(roof, 0.45) : (i + (place == .eastAsia ? 0 : j * 2)) % 3 == 0 ? dark(roof, 0.35) : roof
                dot(x + i, ground - h - 4 + j, i > w - 5 + out ? dark(roof) : tile)
            }
        }
        if place == .eastAsia { // the eaves turn up
            for i in [-2, w + 1] { dot(x + i, ground - h - 2, roof) }
            for i in [1, w - 2] { dot(x + i, ground - h - 5, dark(roof, 0.4)) }
        } else {
            for i in 0...1 { for y in 4...6 { dot(x + w - 3 + i, ground - h - y, dark(hex(0xB87058), 0.45 * Double(i))) } }
        }
    }

    /// Flat roofs: painted two-tone in Latin America, a balcony in South Asia, clay with beam ends in Africa and the Middle East.
    mutating func flatHouse(_ x: Int, _ w: Int, _ h: Int, _ c: Color, _ paint: Color, on: Double) {
        var dice = Dice(state: UInt64(x))
        let place = now.place, tall = h + 4, floor = ground - 6, door = x + w / 2
        shadow(x, width: w, height: tall)
        wall(x, w, tall, c)
        for i in 0..<w { dot(x + i, ground - tall, i > w - 3 ? dark(c, 0.3) : lit(c, 0.6)) }
        for i in stride(from: 2, to: w - 2, by: 4) {
            let on = Double.random(in: 0..<1, using: &dice) < on
            for y in 3...4 { for a in 0...1 { window(x + i + a, ground - tall + y, on) } }
        }
        switch place {
        case .latinAmerica:
            for i in 0..<w {
                dot(x + i, ground - tall + 1, i % 2 == 0 ? hex(0xC4683E) : hex(0x9A4A3A)) // a lip of tiles
                for y in (ground - 3)..<ground { dot(x + i, y, i > w - 3 ? dark(paint) : paint) }
            }
            for i in stride(from: 1, to: w - 2, by: 4) { for a in 0..<4 { dot(x + i + a, ground - tall + 5, a % 2 == 0 ? ink : dark(c, 0.3)) } }
        case .southAsia:
            for i in -1...w { dot(x + i, floor, lit(paint, 0.4)); dot(x + i, floor - 1, i % 2 == 0 ? paint : dark(c, 0.4)) }
            for y in (ground - 5)..<ground { for i in [1, w - 2] { dot(x + i, y, lit(c, 0.5)) } }
        default:
            for i in stride(from: 1, to: w, by: 3) { dot(x + i, ground - tall + 2, wood); dot(x + i, ground - tall - 1, c) }
            for i in 0..<w where i % 3 != 0 { dot(x + i, floor + 1, dark(c, 0.25)) }
        }
        for y in (ground - 4)..<ground { for i in 0...2 where y > ground - 4 || i == 1 { dot(door - 1 + i, y, y == ground - 4 || i == 0 ? lit(paint, 0.2) : paint) } }
    }

    /// The ground floor and front of a shop, over the plain walls.
    mutating func shopfront(_ x: Int, _ w: Int, _ h: Int, _ c: Color, _ tin: Color, on: Double) {
        let place = now.place, evening = on > 0.3
        for i in 1..<(w - 2) { for y in (ground - 5)..<(ground - 1) { if i % 5 == 0 { dot(x + i, y, dark(c, 0.6)) } else { window(x + i, y, evening) } } }
        switch place {
        case .europe: // a canvas awning, and tables out on the cobbles
            for i in 0..<w { for j in 0..<2 { dot(x + i, ground - 7 + j, j == 0 ? lit(tin, 0.35) : i % 3 == 2 ? dark(tin, 0.5) : tin) } }
            for i in stride(from: 1, to: w - 3, by: 6) { art(x + i, ground - 2, ["ttt", " k "], ["t": 0xF4F1E4, "k": 0x33283F]) }
        case .northAmerica: // brick courses, a painted fascia and a fire escape
            for y in (ground - h + 1)..<(ground - 7) { for i in 1..<(w - 2) where (i + y * 2) % 5 == 0 { dot(x + i, y, dark(c, 0.25)) } }
            for i in -1...w { dot(x + i, ground - 7, lit(tin, 0.4)); dot(x + i, ground - 6, tin) }
            if h > 11 { for y in stride(from: ground - h + 2, to: ground - 7, by: 3) { for i in 0..<6 { dot(x + 3 + i, y + 2, ink) }; dot(x + 5, y + 1, ink); dot(x + 6, y, ink) } }
        case .latinAmerica: // paint to the shoulder and a striped shutter
            for i in 0..<w { dot(x + i, ground - 7, lit(tin, 0.3)); dot(x + i, ground - 6, tin) }
            for i in 0..<w where i < 2 || i > w - 4 || i % 5 == 0 { for y in (ground - 5)..<ground { dot(x + i, y, i > w - 3 ? dark(tin) : tin) } }
        case .eastAsia: // a cloth over the door and a lit sign down the side
            for i in 0..<w { dot(x + i, ground - 7, hex(0x5A6478)); dot(x + i, ground - 6, i % 4 == 3 ? dark(tin, 0.5) : tin); if i % 4 != 3 { dot(x + i, ground - 5, tin) } }
            for y in (ground - h - 1)..<(ground - 8) { for i in 0...1 { let mark = (y + i) % 3 == 0 ? hex(0xF4F1E4) : tin; if evening { light(x - 2 + i, y, lit(mark, 0.3)) } else { dot(x - 2 + i, y, mark) } } }
        case .southAsia: // the whole front is signboard, with a tarpaulin under it
            for i in 0..<w { for j in 0..<3 { dot(x + i, ground - 10 + j, j == 1 && i > 1 && i < w - 2 && i % 4 != 0 ? hex(0xF4F1E4) : tin) } }
            for i in -1...w { dot(x + i, ground - 7, lit(hex(0x4D7F92), 0.2)); dot(x + i, ground - 6, i % 4 == 0 ? hex(0x33566A) : hex(0x4D7F92)) }
        default: // an arcade
            for i in 0..<w {
                dot(x + i, ground - 6, c)
                if i % 5 == 0 { for y in (ground - 5)..<ground { dot(x + i, y, i == 0 ? lit(c) : c) } } else if i % 5 != 2 && i % 5 != 3 { dot(x + i, ground - 5, c) }
                if i % 2 == 0 { dot(x + i, ground - 8, tin) }
            }
        }
    }

    /// What stands on the flat roofs of the city.
    mutating func roofGarden(_ x: Int, _ w: Int, _ h: Int, _ c: Color, on: Double) {
        switch now.place {
        case .europe: // slate, with attic windows
            for j in 1...3 { for i in (j / 2)..<(w - j / 2) { dot(x + i, ground - h - j, i > w - 4 ? dark(hex(0x6A6478)) : hex(j == 3 ? 0x8E8AA0 : 0x6A6478)) } }
            for i in stride(from: 2, to: w - 3, by: 3) { window(x + i, ground - h - 2, on > 0.3) }
        case .northAmerica: // the water tank
            art(x + w / 2 - 3, ground - h - 7, ["  dd  ", " dddd ", " bbBB ", " bbBB ", " bbBB ", " k  k ", " k  k "], ["d": 0x5F5A66, "b": 0xA8785C, "B": 0x7A5548, "k": 0x33283F])
        case .eastAsia: // machinery, and a sign nobody can miss
            for i in 1..<(w - 1) where i % 4 != 0 { dot(x + i, ground - h - 1, hex(0xA9A8AE)) }
            for j in 1..<9 { for i in 0...1 { light(x + w - 1 + i, ground - h + j + 1, (j + i) % 3 == 0 ? hex(0xFFFDF5) : hex(0xE8507A)) } }
        case .latinAmerica, .southAsia, .africa: // tanks, dishes and rods for the next floor
            let tank = now.place == .africa ? 0xF0E0C4 : 0x3A3444
            art(x + 1, ground - h - 4, [" tt ", "tttt", "tttt", "k  k"], ["t": tank, "k": 0x5B393F])
            for i in stride(from: 6, to: w - 1, by: 2) { for j in 1...2 { dot(x + i, ground - h - j, hex(0x9A5A44)) } }
        case .australia:
            for i in 0..<(w - 1) { for j in 1...3 where dither(x + i, j, 1.1 - Double(j) * 0.3) { dot(x + i, ground - h - j, hex((i + j) % 3 == 0 ? 0x8FAE56 : 0x5A7A40)) } }
        }
    }

    /// The tree on the horizon that says where you are.
    mutating func landmarkTree(_ x: Int, size: Int) {
        let haze = hex(0xA99AB4), low = mix(hex(0x4C5F45), haze, 0.35), high = mix(hex(0x6F8550), haze, 0.35), tall = size * 3
        switch now.place {
        case .australia: pine(x, tall)
        case .europe: // a poplar
            for y in 1...tall { let half = y < 3 ? 0 : y > tall - 3 ? 1 : 2; for i in -half...half { dot(x + i, ground - y, y < 3 ? mix(wood, haze, 0.35) : dither(x + i, y, i < 0 ? 0.8 : 0.3) ? high : low) } }
        case .northAmerica: // a spruce
            for y in 1...tall { let half = y < 3 ? 0 : (tall - y) / 3 + (y % 3 == 0 ? 1 : 0); for i in -half...half { dot(x + i, ground - y, y < 3 ? mix(wood, haze, 0.35) : i < 0 ? high : low) } }
        case .eastAsia: // a pine, in clouds
            for y in 1...(tall - 2) { dot(x + (y / 4) % 2, ground - y, mix(wood, haze, 0.35)) }
            for (side, y) in [(-3, tall / 2), (3, tall * 2 / 3), (-1, tall - 2)] { for i in -3...3 { for j in 0...1 where abs(i) + j < 4 { dot(x + side + i, ground - y - j, j == 1 ? high : low) } } }
        default: palm(x, tall - 3)
        }
    }

    mutating func sprite(_ x: Int, bottom: Int, _ s: Place.Sprite, flip: Bool = false, within: ClosedRange<Int>? = nil, fire: Color? = nil) {
        let dusk = now.hour >= 17 || now.hour < 6.5
        for (j, row) in s.rows.enumerated() {
            for (i, letter) in (flip ? Array(row.reversed()) : Array(row)).enumerated() where within?.contains(x + i) ?? true {
                let px = x + i, y = bottom - s.rows.count + 1 + j
                if let value = s.colors[letter] { dot(px, y, hex(value)) } else if letter == "k" { window(px, y, dusk) } else if letter == "l" { light(px, y, glow) } else if letter == "f" {
                    if let fire { light(px, y, i % 2 == 0 ? fire : hex(0xC4402F)) } else { dot(px, y, ink) }
                }
            }
        }
    }
}
