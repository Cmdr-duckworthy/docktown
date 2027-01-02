import Foundation

/// Who lives here: names, work and homes.
enum Folk {
    static let names = ["Blue", "Rosie", "Murray", "Odette", "Pip", "Tadeusz", "Ines", "Bao", "Wren", "Juno", "Omar", "Priya", "Fergus", "Noor", "Esi", "Tui", "Kenji", "Marisol", "Dot", "Leif"]
    private static let camp = ["Finds the good firewood", "Knows every berry", "Minds the fire", "Tracks wallaby-sized things", "Collects sticks", "Scrapes hides", "Paints on the rock"]
    private static let later = ["Fixes anything with a hinge", "Grows the flowers", "Bakes all night", "Delivers the post", "Loses footballs", "Fixes roofs", "Teaches the little ones", "Drives the last bus and looks after lost property",
                                "Paints shop signs", "Climbs everything", "Cooks at the stall", "The town doctor", "Sweeps the street before dawn", "Mends shoes", "Sells fruit", "Asks why a lot", "Plays the clarinet", "Nurse on the night shift", "Knows everyone", "Always building something"]

    static func work(_ i: Int, era: Int) -> String { era == 0 && i < camp.count ? camp[i] : later[i] }

    static let homes = [["the rock shelter", "the big tree", "the hide by the fire", "the leaning tree", "the far hide shelter", "the standing stones"],
                        ["the house by the shed", "the workshop", "the red-roofed house", "the market garden", "the farmhouse", "the house under the tree"],
                        ["the corner shop", "the house on the lane", "the red-roofed house", "the bakery", "the general store", "the post office"],
                        ["the crane tower", "the warehouse flats", "the red-roofed house", "the rooftop flats", "the balcony tower", "the skyline towers"]]

    /// What to write when the plot has been rebuilt for `age`.
    static func built(_ plot: Int, age: Int) -> String {
        plot == 2 && age > 1 ? "There's a new street around the red-roofed house. The house itself hasn't changed." : "Finished building \(homes[age][plot])."
    }

    static func plot(of i: Int) -> Int { i < 2 ? 2 : i < 5 ? 0 : i < 7 ? 4 : [5, 1, 3][i % 3] }
}

/// Somebody from another town, as the file that one Docktown makes and another opens.
public struct Postcard: Codable, Equatable {
    public var id: String, name: String, town: String
    /// A kind of flower, or nil for coins.
    public var flower: Int?
    /// What the sender wrote to go with the present.
    public var note: String?

    public static let noteLength = 140
    public static let coins = 20, fileExtension = "docktown"

    /// Files come from outside, so anything odd is refused and names are kept short and on one line.
    public static func read(_ data: Data) -> Postcard? {
        guard data.count < 4096, var card = try? JSONDecoder().decode(Postcard.self, from: data), !card.id.isEmpty, card.id.count <= 64 else { return nil }
        card.name = tidy(card.name)
        card.town = tidy(card.town)
        card.note = card.note.map { tidy($0, to: noteLength) }.flatMap { $0.isEmpty ? nil : $0 }
        if let flower = card.flower, !Growth.flowers.indices.contains(flower) { return nil }
        return card.name.isEmpty || card.town.isEmpty ? nil : card
    }

    public static func tidy(_ name: String, to length: Int = 24) -> String {
        String(name.components(separatedBy: .controlCharacters.union(.newlines)).joined(separator: " ").trimmingCharacters(in: .whitespaces).prefix(length))
    }
}

extension Postcard {
    public init(name: String, town: String, flower: Int? = nil, note: String = "") {
        let town = Postcard.tidy(town), note = Postcard.tidy(note, to: Postcard.noteLength)
        self.init(id: UUID().uuidString, name: name, town: town.isEmpty ? "a town on another Dock" : town, flower: flower, note: note.isEmpty ? nil : note)
    }
}
