/// The time, the season and whatever is going on.
public struct Moment {
    public enum Event: String { case rain, snowfall, picnic, fight, lanterns, stars }

    public var hour: Double
    public var day: Int
    /// 0 is the first day of spring, 1 summer, 2 autumn, 3 winter.
    public var season: Double
    public var event: Event?
    public var place = Place.australia
    public var visitor: Visitor?
    /// Nothing else gets in the way of a celebration, except snow. A banner is only a banner.
    public var occasions: Set<Occasion> = [] {
        didSet { if event != .snowfall && occasions.contains(where: { if case .banner = $0 { return false } else { return true } }) { event = nil } }
    }

    public init(hour: Double, day: Int, season: Double, event: Event?) {
        (self.hour, self.day, self.season, self.event) = (hour, day, season, event)
    }

    init(hour: Double, season: Double, _ occasion: Occasion) {
        self.init(hour: hour, day: 0, season: season, event: nil)
        occasions = [occasion]
    }

    /// `dayOfYear` starts at 1. The look changes a little each week.
    public init(hour: Double, day: Int, dayOfYear: Int, southern: Bool) {
        let week = Double((dayOfYear + 305) % 365 / 7) // weeks since 1 March
        let season = (week * 7 / 365 * 4 + (southern ? 2 : 0)).truncatingRemainder(dividingBy: 4)
        self.init(hour: hour, day: day, season: season, event: nil)
        event = pick()
        visitor = Visitor.due(day: day, hour: hour)
    }

    init(hour: Double, visitor: Visitor) {
        self.init(hour: hour, day: 0, season: 1.5, event: nil)
        self.visitor = visitor
    }

    /// Things to look at without waiting for them.
    public static let previews: [(name: String, moment: Moment)] = [
        ("Spring", Moment(hour: 10, day: 0, season: 0.35, event: nil)),
        ("Summer Water Fight", Moment(hour: 15, day: 1, season: 1.5, event: .fight)),
        ("Autumn", Moment(hour: 16, day: 2, season: 2.5, event: nil)),
        ("Winter Snowball Fight", Moment(hour: 15, day: 0, season: 3.5, event: .fight)),
        ("Rain", Moment(hour: 13, day: 1, season: 2.3, event: .rain)),
        ("Picnic", Moment(hour: 12.5, day: 2, season: 1.2, event: .picnic)),
        ("Lantern Night", Moment(hour: 20, day: 0, season: 1.5, event: .lanterns)),
        ("Stargazing", Moment(hour: 21, day: 1, season: 1.5, event: .stars)),
        ("Rare Visitor", Moment(hour: 16, visitor: .circus)),
        ("Birthday", Moment(hour: 13, season: 1.2, .birthday)),
        ("New Year's Eve", Moment(hour: 23.95, season: 1.3, .newYearsEve)),
        ("Chinese New Year", Moment(hour: 19, season: 1.7, .lunarNewYear)),
        ("Easter", Moment(hour: 9, season: 0.4, .easter)),
        ("Halloween", Moment(hour: 19, season: 2.6, .halloween)),
        ("Summer Christmas", Moment(hour: 17.6, season: 1.3, .christmas)),
        ("Winter Christmas", Moment(hour: 19, season: 3.3, .christmas)),
    ]

    /// The weather is made up; most of the time nothing special is on.
    private func pick() -> Event? {
        func chance(_ salt: Int) -> Double { // the same all day long
            var dice = Dice(state: UInt64(bitPattern: Int64(day &* 97 &+ salt)))
            return Double.random(in: 0..<1, using: &dice)
        }
        let spell = chance(10 + Int(hour) / 3)
        if snow > 0.3 { if spell < 0.3 { return .snowfall } } else if spell < 0.12 { return .rain }
        if hour >= 11.5 && hour < 14 && season < 2.2 && chance(1) < 0.5 { return .picnic }
        if hour >= 14.5 && hour < 16.5 && (snow > 0.5 || (season >= 1 && season < 2)) && chance(2) < 0.6 { return .fight }
        if hour >= 18.5 && hour < 22.5 {
            let night = chance(3)
            return night < 0.3 ? .lanterns : night < 0.6 && hour >= 19.5 ? .stars : nil
        }
        return nil
    }

    private func ramp(_ from: Double, _ to: Double) -> Double { min(1, max(0, (season - from) / (to - from))) }

    var blossom: Double { ramp(0, 0.2) * (1 - ramp(0.5, 1)) }
    var leaves: Double { season < 1 ? ramp(0, 0.4) : 1 - ramp(2.3, 2.95) }
    var turned: Double { season < 1 ? 0 : ramp(2, 2.5) } // how far the leaves have changed colour
    var snow: Double { ramp(3, 3.4) * (1 - ramp(3.7, 4)) }

    static func check() {
        let north = Moment(hour: 12, day: 0, dayOfYear: 15, southern: false), south = Moment(hour: 12, day: 0, dayOfYear: 15, southern: true)
        precondition(north.snow > 0.8 && north.leaves == 0 && south.snow == 0 && south.leaves == 1, "January is winter in the north only")
        var seen: Set<String> = [], last = Moment(hour: 17, day: 0, dayOfYear: 1, southern: true)
        for day in 1...730 {
            let now = Moment(hour: 17, day: day, dayOfYear: (day - 1) % 365 + 1, southern: true)
            precondition(abs(now.leaves - last.leaves) < 0.21 && abs(now.snow - last.snow) < 0.3, "seasons change gradually")
            last = now
            for hour in 0..<24 {
                let m = Moment(hour: Double(hour), day: day, dayOfYear: (day - 1) % 365 + 1, southern: true)
                if let event = m.event { seen.insert(event.rawValue) }
                precondition(m.event != .picnic || m.snow == 0)
            }
        }
        precondition(seen.count == 6, "everything happens some time")
    }
}
