/// Everything the town remembers between launches.
/// Not called Progress, which Foundation already has.
public struct Growth: Codable, Equatable {
    public struct Flower: Codable, Equatable {
        public var kind: Int
        public var planted: Int // the day
    }

    public var minutes = 0 // with the Mac on; nothing happens while it is off
    public var coins = 0
    public var built = 0 // how many plots have been rebuilt, counting every age
    public var garden: [Flower] = []
    public var extras: Set<String> = []
    public internal(set) var diary: [Entry] = []
    public internal(set) var written = 0 // the last hour in the diary
    public internal(set) var album: [String: Int] = [:] // visitors photographed, and the day
    public var couple = ["", ""] // their names, if somebody gave them any
    public internal(set) var guest: Guest?
    public internal(set) var postcards: [String] = [] // sent and received, so that each works once
    public var town = ""

    public init() {}

    /// Anything a town saved by an older version lacks keeps its starting value. Losing a town is not an option.
    public init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, _ value: inout T) throws { value = try saved.decodeIfPresent(T.self, forKey: key) ?? value }
        try read(.minutes, &minutes)
        try read(.coins, &coins)
        try read(.built, &built)
        try read(.garden, &garden)
        try read(.extras, &extras)
        try read(.diary, &diary)
        try read(.written, &written)
        try read(.album, &album)
        try read(.couple, &couple)
        try read(.postcards, &postcards)
        try read(.town, &town)
        guest = try saved.decodeIfPresent(Guest.self, forKey: .guest)
        if couple.count != 2 { couple = ["", ""] }
    }

    /// Puts up buildings until there are `count`, and says so in the diary.
    private mutating func raise(to count: Int) {
        while built < count {
            note(Folk.built(Town.order[built % Growth.plots], age: built / Growth.plots + 1))
            built += 1
        }
    }

    public static let ages = ["Cave Camp", "Village", "Town", "City"]
    static let plots = 6
    // shortcut: guesses from the plan, tune once it has been played
    static let starts = [0, 10, 60, 200] // hours until each age begins
    static let pace = [0, 2, 6, 10] // hours between new buildings
    static let prices = [0, 60, 180, 300]

    public static let flowers = [("Rose", 0xE8607A), ("Sunflower", 0xF0B850), ("Daisy", 0xF4F1E4), ("Lavender", 0xB39AD0), ("Poppy", 0xEF6A3C)]
    public static let flowerPrice = 20
    public static let gardenSize = 8
    public static let extras = [("Bench", 40), ("Lamp Posts", 80), ("Bunting", 120)]

    /// The age that has begun, going by hours alone.
    var begun: Int { Growth.starts.lastIndex { minutes >= $0 * 60 } ?? 0 }

    public var ageName: String { Growth.ages[(built + Growth.plots - 1) / Growth.plots] }

    /// The next age and the whole hours left until it, or nil in the city.
    public var next: (name: String, hours: Int)? {
        let age = begun + 1
        guard age < Growth.starts.count else { return nil }
        return (Growth.ages[age], (Growth.starts[age] * 60 - minutes + 59) / 60)
    }

    /// Call for each minute the Mac is on: earns a coin, and the townsfolk put up what is due.
    public mutating func minute() {
        minutes += 1
        coins += 1
        let age = begun
        guard age > 0 else { return }
        let due = (minutes - Growth.starts[age] * 60) / (Growth.pace[age] * 60) + 1
        raise(to: (age - 1) * Growth.plots + min(Growth.plots, due))
    }

    /// What the next building costs, or nil when this age has nothing left to build.
    public var buildingPrice: Int? { built < begun * Growth.plots ? Growth.prices[built / Growth.plots + 1] : nil }

    public mutating func build() {
        guard let price = buildingPrice, coins >= price else { return }
        coins -= price
        raise(to: built + 1)
    }

    public mutating func plant(_ kind: Int, day: Int) {
        guard Growth.flowers.indices.contains(kind), garden.count < Growth.gardenSize, coins >= Growth.flowerPrice else { return }
        coins -= Growth.flowerPrice
        garden.append(Flower(kind: kind, planted: day))
    }

    public mutating func buy(_ extra: String) {
        guard let price = Growth.extras.first(where: { $0.0 == extra })?.1, !extras.contains(extra), coins >= price else { return }
        coins -= price
        extras.insert(extra)
    }

    /// The same town as it will look once `age` is finished.
    public func imagining(age: Int) -> Growth {
        var copy = self
        copy.built = age * Growth.plots
        return copy
    }

    static func check() {
        var p = Growth()
        for _ in 0..<599 { p.minute() }
        precondition(p.built == 0 && p.coins == 599 && p.next! == ("Village", 1) && p.buildingPrice == nil)
        p.minute()
        precondition(p.built == 1 && p.ageName == "Village" && p.buildingPrice == 60)
        for _ in 0..<9 { p.build() }
        precondition(p.built == 6 && p.coins == 300, "coins cannot buy the next age")
        for i in 0..<9 { p.plant(i % 5, day: 0) }
        p.buy("Bench"); p.buy("Bench"); p.buy("Moon")
        precondition(p.garden.count == 8 && p.coins == 100 && p.extras == ["Bench"])
        p.coins = 10
        p.buy("Bunting"); p.plant(0, day: 0)
        precondition(p.coins == 10)
        var last = p.built
        for _ in 0..<(300 * 60) {
            p.minute()
            precondition(p.built - last <= 1, "buildings go up one at a time")
            last = p.built
        }
        precondition(p.built == 18 && p.ageName == "City" && p.next == nil)
    }
}
