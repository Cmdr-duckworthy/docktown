import Foundation

/// The town diary, the album and visits between towns.
extension Growth {
    public struct Entry: Codable, Equatable {
        public var hour: Int // counted from the first day, by the Mac's clock
        public var text: String
    }

    public struct Guest: Codable, Equatable {
        public var name: String, town: String, day: Int
        public var note: String?
    }

    static let diaryLength = 60

    public mutating func note(_ text: String) {
        diary.append(Entry(hour: written, text: text))
        diary.removeFirst(max(0, diary.count - Growth.diaryLength))
    }

    /// For things that would otherwise be noted every minute.
    public mutating func noteOncePerDay(_ text: String) {
        if !diary.contains(where: { $0.hour / 24 == written / 24 && $0.text == text }) { note(text) }
    }

    /// Writes up every hour since the last one, also those when the Mac was off, though no more than two days of them.
    public mutating func catchUp(to hour: Int, moment: (Int) -> Moment) {
        if written == 0 || hour < written - 26 { // a new diary, or the clock was wrong before
            written = hour
            if diary.isEmpty { note("Someone bought a notebook, so now we have a town diary.") }
            return
        }
        guard hour > written else { return } // also after flying west
        for h in (max(written, hour - 48) + 1)...hour {
            let before = moment(h - 1), now = moment(h)
            written = h
            if let line = story(now, before: before) { note(line) }
        }
    }

    /// Whoever is passing through. The whale needs a river; without one the wombat comes.
    public func visitor(_ now: Moment) -> Visitor? {
        now.visitor == .whale && !(now.place == .australia && built >= 15) ? .wombat : now.visitor
    }

    private func story(_ now: Moment, before: Moment) -> String? {
        if let visitor = visitor(now) { return visitor.diary }
        if Int(now.hour) == 8, let line = now.occasions.compactMap(\.diary).first { return line }
        if let event = now.event, event != before.event { return event.diary(snow: now.snow > 0) }
        var dice = Dice(state: UInt64(bitPattern: Int64(now.day &* 24 &+ Int(now.hour) &+ 99)))
        guard now.hour >= 7, now.hour < 22, Int.random(in: 0..<4, using: &dice) == 0 else { return nil }
        return gossip(now.place, &dice)
    }

    private func gossip(_ place: Place, _ dice: inout Dice) -> String {
        let era = (built + Growth.plots / 2) / Growth.plots, folk = Array(2..<Town.headcount[era]).shuffled(using: &dice).map { Folk.names[$0] }, (a, b) = (folk[0], folk[1])
        let couple = "\(name(0)) and \(name(1))"
        var lines = ["\(a) and \(b) aren't talking. Something about a ladder.", "\(couple) took the long way home.", "The cat slept on one roof all morning, then went and slept on another one.",
                     "\(a) told \(b) a secret and now everyone knows."]
        if era == 0 {
            lines += ["\(a) invented the wheel and \(b) sat on it.", "\(a) drew \(b) on the rock. Looks nothing like \(b).", "The fire nearly went out. \(a) reckons it didn't.", "\(a) found a really good stick."]
        } else {
            lines += ["The kittens got into \(a)'s washing.", "\(a) won the raffle and gave the prize to \(b).", "\(a) painted the door green, then blue, then green again."]
        }
        if era >= 2 {
            let animal = place.animal
            lines += ["\(animal.capitalizedFirst) pinched \(a)'s lunch.", "\(animal.capitalizedFirst) pinched a pie. \(b) just stood there and watched.", "The lunch queue went right around the corner.", "\(a) lost an umbrella and somehow came home with three."]
        }
        return lines.randomElement(using: &dice)!
    }

    public func name(_ i: Int) -> String { i < 2 && !couple[i].isEmpty ? couple[i] : Folk.names[i] }

    /// Returns whether it is a new one.
    @discardableResult public mutating func photograph(_ visitor: Visitor, day: Int) -> Bool {
        guard album[visitor.rawValue] == nil else { return false }
        album[visitor.rawValue] = day
        note("New photo in the album: \(visitor.name).")
        return true
    }

    /// Somebody who feels like a trip, but never one of the couple.
    public var traveller: String { Folk.names[Int.random(in: 2..<Town.headcount[(built + Growth.plots / 2) / Growth.plots])] }

    /// Call once the postcard has really gone; it costs what it carries, unless the traveller left by themselves.
    public mutating func sent(_ card: Postcard, price: Int = Postcard.coins) {
        guard !postcards.contains(card.id), coins >= price else { return }
        coins -= price
        postcards.append(card.id)
        note("\(card.name) packed a bag and set off for another town.")
    }

    /// Each postcard works once, and not in the town that sent it. Returns what it brought.
    public mutating func welcome(_ card: Postcard, day: Int) -> String? {
        guard !postcards.contains(card.id) else { return nil }
        postcards.append(card.id)
        guest = Guest(name: card.name, town: card.town, day: day, note: card.note)
        var gift = "\(Postcard.coins) coins"
        if let kind = card.flower, garden.count < Growth.gardenSize {
            garden.append(Flower(kind: kind, planted: day))
            gift = "a \(Growth.flowers[kind].0.lowercased()) for the garden"
        } else {
            coins += Postcard.coins
        }
        note("\(card.name) turned up from \(card.town) with \(gift).")
        if let words = card.note { note("Note from \(card.town): “\(words)”") }
        return gift
    }

    /// A traveller stays for the day and the next.
    func guest(on day: Int) -> Guest? { guest.flatMap { (0...1).contains(day - $0.day) ? $0 : nil } }

    static func checkDiary() {
        // A town saved by an older version, with none of the newer fields.
        let old = try! JSONDecoder().decode(Growth.self, from: Data(#"{"minutes":700,"coins":42,"built":1,"garden":[{"kind":0,"planted":5}],"extras":["Bench"]}"#.utf8))
        precondition(old.coins == 42 && old.built == 1 && old.garden.count == 1 && old.extras == ["Bench"] && old.diary.isEmpty && old.name(0) == "Blue")
        precondition(try! JSONDecoder().decode(Growth.self, from: JSONEncoder().encode(old)) == old)

        func moment(_ h: Int) -> Moment { Moment(hour: Double(h % 24), day: h / 24, dayOfYear: h / 24 % 365 + 1, southern: true) }
        var p = old
        p.catchUp(to: 1000 * 24 + 9, moment: moment)
        precondition(p.diary.count == 1)
        p.catchUp(to: 1100 * 24, moment: moment)
        precondition(p.diary.count > 5 && p.diary.dropFirst().allSatisfy { $0.hour > 1098 * 24 } && p.written == 1100 * 24, "two days at most")
        let same = p
        p.catchUp(to: 1100 * 24, moment: moment)
        p.catchUp(to: 1100 * 24 - 10, moment: moment)
        precondition(p == same)
        for h in 1...2000 { p.catchUp(to: 1100 * 24 + h, moment: moment) }
        precondition(p.diary.count == diaryLength)

        precondition(p.photograph(.ufo, day: 3) && !p.photograph(.ufo, day: 4) && p.album == ["ufo": 3])
        let card = Postcard(id: "x", name: "Wren", town: "Riverbend", flower: 1)
        precondition(Postcard.read(try! JSONEncoder().encode(card)) == card)
        for bad in ["", "{}", #"{"id":"x","name":" ","town":"a"}"#, #"{"id":"x","name":"a","town":"a","flower":99}"#] { precondition(Postcard.read(Data(bad.utf8)) == nil, bad) }
        precondition(Postcard.read(Data(#"{"id":"x","name":"a\nb","town":"\#(String(repeating: "t", count: 99))"}"#.utf8)).map { $0.name == "a b" && $0.town.count == 24 } == true)
        var other = Growth()
        p.sent(card)
        precondition(p.coins == 22 && p.welcome(card, day: 5) == nil, "not back to its own town")
        precondition(other.welcome(card, day: 5) != nil && other.welcome(card, day: 5) == nil && other.garden.count == 1 && other.guest(on: 6) != nil && other.guest(on: 7) == nil)
        let letter = Postcard(name: "Pip", town: " ", note: " See you\nat six \(String(repeating: "x", count: 200))")
        precondition(letter.town == "a town on another Dock" && letter.note!.hasPrefix("See you at six") && letter.note!.count == Postcard.noteLength)
        precondition(Postcard.read(try! JSONEncoder().encode(letter)) == letter && Postcard(name: "Pip", town: "a", note: " ").note == nil)
        precondition(other.welcome(letter, day: 6) == "20 coins" && other.guest(on: 6)?.note == letter.note && other.diary.last!.text.contains("See you at six"))
        let coins = p.coins
        p.sent(letter, price: 0)
        precondition(p.coins == coins && p.postcards.contains(letter.id))
        precondition(Growth().visitor(Moment(hour: 9, visitor: .whale)) == .wombat && Growth().imagining(age: 3).visitor(Moment(hour: 9, visitor: .whale)) == .whale)
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}

private extension Occasion {
    var diary: String? {
        switch self {
        case .birthday: return "It's a birthday today, so we had cake for breakfast."
        case .party: return "The balloons are up for today's party."
        case .banner: return nil
        case .newYearsEve: return "Nobody's going to bed tonight."
        case .newYearsDay: return "Happy new year! Pretty quiet until lunch, though."
        case .lunarNewYear: return "Red lanterns all down the street and a dragon dancing underneath."
        case .easter: return "Someone hid eggs everywhere last night."
        case .halloween: return "The kids are ghosts again."
        case .christmas: return "The tree's up and most of the lights work."
        case .national: return "The flags are out for the national day."
        }
    }
}

private extension Moment.Event {
    func diary(snow: Bool) -> String {
        switch self {
        case .rain: return "It rained. Everyone ran inside except the two with the umbrella."
        case .snowfall: return "It snowed on everything, cat included."
        case .picnic: return "Those two had a picnic by the fire."
        case .fight: return snow ? "Big snowball fight. No idea who won." : "There was a water fight and everyone got soaked."
        case .lanterns: return "The lanterns are up tonight."
        case .stars: return "Clear night, so the telescope came out."
        }
    }
}
