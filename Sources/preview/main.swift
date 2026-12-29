// Writes frames of the town as raw RGBA so they can be looked at without a Mac:
//   swift run preview 300 12 19.5 2 > town.rgba     (width, then the hours to draw, 40 frames each)
import Foundation
import Town

Town.check()
let numbers = CommandLine.arguments.dropFirst().compactMap(Double.init)
for hour in numbers.dropFirst() {
    var town = Town(width: Int(numbers[numbers.startIndex]), hour: hour, day: 0)
    for _ in 0..<40 {
        town.step(hour: hour, day: 0)
        FileHandle.standardOutput.write(Data(town.pixels()))
    }
}
