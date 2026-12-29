// Writes the town as raw RGBA, 300 x 36, so it can be looked at without a Mac:
//   swift run preview 40 2:12 9:19.5 > town.rgba     (frames each, then plots built : hour)
import Foundation
import Town

Town.check()
let frames = CommandLine.arguments.dropFirst().first.flatMap(Int.init) ?? 0
for scene in CommandLine.arguments.dropFirst(2) {
    let parts = scene.split(separator: ":").compactMap { Double($0) }
    var progress = Progress()
    progress.built = Int(parts[0])
    progress.coins = 1000
    if progress.built % 6 == 0 && progress.built > 0 { // show off a planted garden and the extras
        for i in 0..<8 { progress.plant(i % 5, day: [0, 12, 25, 45][i / 2]) }
        for extra in Progress.extras { progress.buy(extra.0) }
    }
    var town = Town(progress: progress, hour: parts[1], day: 50)
    for _ in 0..<frames {
        town.step(hour: parts[1], day: 50)
        FileHandle.standardOutput.write(Data(town.pixels()))
    }
}
