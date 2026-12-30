// Writes the town as raw RGBA, 300 x 36, so it can be looked at without a Mac:
//   swift run preview 40 2:12 9:19.5:3.4:stars > town.rgba     (frames each, then plots built : hour : season : event)
//   swift run preview 40 18:0:Halloween              (or the name of a preview)
//   swift run preview 40 18:11:1.5:ufo               (or a rare visitor)
//   POKE=animal swift run preview 40 18:11:1.5       (click on something first: person, cat or animal)
//   GUEST=1 swift run preview 40 18:11               (with a traveller from another town)
import Foundation
import Town

Town.check()
let frames = CommandLine.arguments.dropFirst().first.flatMap(Int.init) ?? 0
for scene in CommandLine.arguments.dropFirst(2) {
    let fields = scene.split(separator: ":").map(String.init), parts = fields.compactMap(Double.init)
    let named = Moment.previews.first { $0.name == fields.last }?.moment
    var now = named ?? Moment(hour: parts[1], day: 50, season: parts.count > 2 ? parts[2] : 1.5, event: fields.last.flatMap(Moment.Event.init))
    now.place = fields.last.flatMap(Place.init(rawValue:)) ?? ProcessInfo.processInfo.environment["PLACE"].flatMap(Place.init(rawValue:)) ?? .australia
    now.visitor = fields.last.flatMap(Visitor.init(rawValue:)) ?? now.visitor
    var progress = Growth()
    progress.built = Int(parts[0])
    progress.coins = 1000
    if progress.built % 6 == 0 && progress.built > 0 { // show off a planted garden and the extras
        for i in 0..<8 { progress.plant(i % 5, day: [0, 12, 25, 45][i / 2]) }
        for extra in Growth.extras { progress.buy(extra.0) }
    }
    var town = Town(progress: progress, now: now)
    let postcard = Postcard(name: "Wren", town: "Riverbend", flower: nil)
    if ProcessInfo.processInfo.environment["GUEST"] != nil { _ = progress.welcome(postcard, day: 50); town.progress = progress }
    if let poke = ProcessInfo.processInfo.environment["POKE"] { _ = town.tap(poke == "cat" ? .cat : poke == "animal" ? .animal : .person(3)) }
    for _ in 0..<frames {
        town.step(now)
        FileHandle.standardOutput.write(Data(town.pixels()))
    }
}
