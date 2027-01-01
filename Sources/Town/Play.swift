/// What happens when somebody clicks on the town.
extension Town {
    public enum Target: Equatable { case person(Int), cat, kitten(Int), animal, visitor(Visitor), traveller }

    /// The words for a small card beside the town.
    public struct Reply {
        public var title: String, text: String
    }

    private var pokes: [(Target, x: ClosedRange<Int>, y: ClosedRange<Int>)] {
        var all: [(Target, x: ClosedRange<Int>, y: ClosedRange<Int>)] = []
        for (i, p) in people.enumerated() where p.doing != .asleep { all.append((.person(i), p.x...(p.x + 2), (ground - 6)...(ground - 1))) }
        all.append((.cat, cat.x...(cat.x + 9), (ground - 5 - cat.up)...(ground - 1 - cat.up)))
        for (i, k) in kittens.enumerated() { all.append((.kitten(i), k.x...(k.x + 4), (ground - 3)...(ground - 1))) }
        if let (x, _) = animal, fled == 0 { all.append((.animal, x...(x + 7), (ground - 6)...(ground - 1))) }
        if let x = traveller?.x { all.append((.traveller, x...(x + 2), (ground - 6)...(ground - 1))) }
        if let v = visitor, let spot = v.spot(beat: beat) {
            let rows = v.sprite.rows
            all.append((.visitor(v), spot.x...(spot.x + rows[0].count - 1), (spot.bottom - rows.count + 1)...spot.bottom))
        }
        return all
    }

    /// What is under this pixel, or within two of it: everyone here is tiny.
    public func target(x: Int, y: Int) -> Target? {
        pokes.filter { x >= $0.x.lowerBound - 2 && x <= $0.x.upperBound + 2 && y >= $0.y.lowerBound - 2 && y <= $0.y.upperBound + 2 }
            .min { far($0.x, $0.y, x, y) < far($1.x, $1.y, x, y) }?.0
    }

    private func far(_ xs: ClosedRange<Int>, _ ys: ClosedRange<Int>, _ x: Int, _ y: Int) -> Int {
        max(xs.lowerBound - x, x - xs.upperBound, 0) * 100 + max(ys.lowerBound - y, y - ys.upperBound, 0) * 100 + abs(xs.lowerBound + xs.upperBound - 2 * x)
    }

    public mutating func tap(_ target: Target) -> Reply {
        switch target {
        case .person(let i):
            let who = i == 1 ? 0 : i // the couple stop together
            if people[who].doing == .walking { people[who].doing = .idle }
            people[who].wait = 28
            let home = Folk.plot(of: i), text = "\(Folk.work(i, era: era)). Lives at \(Folk.homes[age(ofPlot: home)][home])."
            let snow = now.snow > 0.5
            if snow || now.season >= 1 && now.season < 2 && now.hour >= 8 && now.hour < 18 {
                thrown = (people[i].x + 1, 14, snow)
                return Reply(title: progress.name(i), text: text + (snow ? " Now has snow in one ear." : " Now quite wet."))
            }
            people[who].heart = 24
            return Reply(title: progress.name(i), text: text)
        case .cat:
            petted = (cat.x + 4, ground - 10 - cat.up, 24)
            return Reply(title: "The Cat", text: cat.napping ? "Purrs without waking up." : "Allows it, for now.")
        case .kitten(let i):
            petted = (kittens[i].x + 1, ground - 8, 24)
            return Reply(title: ["Marmalade", "Ash", "Biscuit"][i], text: "A kitten. Very busy.")
        case .animal:
            fled = Town.fleeing
            return Reply(title: "Shoo!", text: "\(now.place.animal.capitalizedFirst) leaves, and will be back for the leftovers in a minute.")
        case .visitor(let v): return Reply(title: v.name, text: v.diary)
        case .traveller:
            let guest = progress.guest(on: now.day)
            return Reply(title: guest?.name ?? "A traveller", text: "Visiting from \(guest?.town ?? "another town")." + (guest?.note.map { "\n“\($0)”" } ?? ""))
        }
    }

    static let fleeing = 60 * framesPerSecond

    var visitor: Visitor? { progress.visitor(now) }

    /// The town's hanger-on works its way between the bin and the barbecue.
    var animal: (x: Int, face: Int)? {
        guard era >= 2, now.hour >= 6.5, now.hour < 18 else { return nil }
        let walk = beat / 5 % 80
        return (84 + (walk < 40 ? walk : 80 - walk), walk < 40 ? 1 : -1)
    }

    var traveller: (x: Int, face: Int)? {
        guard progress.guest(on: now.day) != nil, now.hour >= 7, now.hour < 22 else { return nil }
        let walk = beat / 3 % 400
        return (50 + (walk < 200 ? walk : 400 - walk), walk < 200 ? 1 : -1)
    }

    func drawPlay(_ c: inout Canvas) {
        if let (x, face) = animal {
            let gone = Town.fleeing - fled
            if fled == 0 {
                c.hangerOn(x, face: face, beat: beat)
            } else if gone < 90 { // birds take off, the others run
                c.sprite(x + gone * 2, bottom: ground - 1 - (now.place.animalFlies ? gone / 2 : beat % 4 / 2), now.place.look.animal[0], within: 5...(c.width - 6))
            }
        }
        if let (x, face) = traveller {
            c.person(x, Look(wear: hex(0x3F8A7A), skin: hex(0xC98C61), hair: hex(0xD9482F)), face: face, pose: beat % 4 < 2 ? .stride : .stand) // a red hat
            c.art(face > 0 ? x - 4 : x + 4, ground - 4, [" k ", "bbb", "bBb"], ["k": 0x33283F, "b": 0xA8683C, "B": 0x7A4A2C])
        }
    }

    func drawThrow(_ c: inout Canvas) {
        if let (x, y, left) = petted { c.heart(x, y - (24 - left) / 8, big: false) }
        guard let (x, left, snow) = thrown else { return }
        let ball = hex(snow ? 0xF9F4F3 : 0x7CC7C4), y = ground - 5
        if left > 8 { // on its way
            let to = 14 - left
            for i in 0...1 { for j in 0...1 { c.light(x - 24 + to * 4 + i, y - 10 + to * 2 + j, ball) } }
        } else {
            for (dx, dy) in [(-3, 0), (3, 0), (-2, -2), (2, -2), (0, -3), (0, 1)] { c.light(x + dx * (10 - left) / 6, y + dy * (10 - left) / 6, ball) }
        }
    }

    static func checkPlay() {
        let seasons = [("summer", 1.5), ("autumn", 2.5), ("winter", 3.5)]
        for (name, season) in seasons {
            for age in 0..<4 {
                let now = Moment(hour: 11, day: 1, season: season, event: nil)
                var town = Town(progress: Growth().imagining(age: age), now: now)
                precondition(town.pokes.count == town.people.count + 1 + town.kittens.count + (age >= 2 ? 1 : 0), name)
                precondition(town.target(x: 150, y: 2) == nil, "clicks on the sky go through")
                precondition(town.pokes.allSatisfy { town.target(x: $0.x.lowerBound, y: $0.y.upperBound) != nil })
                for (target, _, _) in town.pokes {
                    precondition(!town.tap(target).title.isEmpty)
                    for _ in 0..<5 { town.step(now) }
                    precondition(!town.pixels().isEmpty)
                }
                let x = town.people[0].x
                _ = town.tap(.person(1))
                for _ in 0..<20 { town.step(now) }
                precondition(town.people[0].x == x && town.people[1].x == x + 5, "they stop when spoken to")
                guard age >= 2 else { continue }
                _ = town.tap(.animal)
                precondition(!town.pokes.contains { $0.0 == .animal })
                for _ in 0..<fleeing { town.step(now) }
                precondition(town.pokes.contains { $0.0 == .animal }, "it always comes back")
            }
        }
        for visitor in Visitor.allCases {
            let now = Moment(hour: visitor == .ufo ? 20 : 11, visitor: visitor)
            var town = Town(progress: Growth().imagining(age: 3), now: now), caught = false
            for _ in 0..<2200 {
                town.step(now)
                if let spot = visitor.spot(beat: town.beat), spot.x > 10, spot.x < 250, !caught {
                    caught = town.pokes.contains { $0.0 == .visitor(visitor) } && !town.pixels().isEmpty
                }
            }
            precondition(caught, "\(visitor) never came")
        }
    }
}
