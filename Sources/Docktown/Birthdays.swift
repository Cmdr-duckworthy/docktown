import AppKit
import EventKit

/// What is on today? Looks in the Mac's calendars, if allowed, and at birthdays typed into the menu.
/// Reads only today's events, changes nothing and sends nothing anywhere.
final class Birthdays {
    struct Typed: Codable, Equatable {
        var name: String
        var month: Int
        var day: Int
    }

    private let store = EKEventStore()
    private(set) var today: [String] = []
    /// Today's other events worth dressing up for, with the calendar's colour.
    private(set) var plans: [(title: String, party: Bool, color: Int)] = []

    var typed: [Typed] {
        get { UserDefaults.standard.data(forKey: "birthdays").flatMap { try? JSONDecoder().decode([Typed].self, from: $0) } ?? [] }
        set {
            if let data = try? JSONEncoder().encode(newValue) { UserDefaults.standard.set(data, forKey: "birthdays") }
            look()
        }
    }

    var usesCalendar: Bool {
        get { UserDefaults.standard.object(forKey: "calendarBirthdays") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: "calendarBirthdays") }
    }

    var allowed: Bool {
        let status = EKEventStore.authorizationStatus(for: .event)
        if #available(macOS 14, *) { return status == .fullAccess }
        return status == .authorized
    }

    /// macOS shows its question only if it has not been answered yet.
    func ask() {
        let done: (Bool, Error?) -> Void = { [weak self] _, _ in DispatchQueue.main.async { self?.look() } }
        if #available(macOS 14, *) { store.requestFullAccessToEvents(completion: done) } else { store.requestAccess(to: .event, completion: done) }
    }

    func look(on date: Date = Date()) {
        let calendar = Calendar(identifier: .gregorian), parts = calendar.dateComponents([.month, .day], from: date)
        today = typed.filter { $0.month == parts.month && $0.day == parts.day }.map { "\($0.name)'s birthday" }
        plans = []
        guard usesCalendar, allowed else { return }
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return }
        for event in store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil)) {
            let title = event.title ?? "A birthday"
            if event.calendar?.type == .birthday || Birthdays.isBirthday(title) {
                if !today.contains(title) { today.append(title) }
            } else if event.calendar?.type != .subscription, event.isAllDay || Birthdays.isParty(title), !plans.contains(where: { $0.title == title }) {
                plans.append((title, Birthdays.isParty(title), Birthdays.rgb(event.calendar?.color)))
            }
        }
    }

    private static func rgb(_ color: NSColor?) -> Int {
        guard let c = color?.usingColorSpace(.sRGB) else { return 0xF0B850 }
        return Int(c.redComponent * 255) << 16 | Int(c.greenComponent * 255) << 8 | Int(c.blueComponent * 255)
    }

    /// A few words are enough for a party. Other all-day events get a banner, and ordinary appointments nothing.
    static func isParty(_ title: String) -> Bool {
        let words = title.lowercased().split { !$0.isLetter }
        guard !zip(words, words.dropFirst()).contains(where: { $0 == "third" && $1 == "party" }) else { return false }
        return !Set(words).isDisjoint(with: ["party", "wedding", "graduation", "festival", "concert", "celebration", "housewarming"])
    }

    static func isBirthday(_ title: String) -> Bool {
        ["birthday", "bday", "b-day"].contains { title.localizedCaseInsensitiveContains($0) }
    }
}
