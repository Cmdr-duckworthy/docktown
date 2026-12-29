import EventKit

/// Whose birthday is it? Looks in the Mac's calendars, if allowed, and at names typed into the menu.
/// Reads only birthdays, changes nothing and sends nothing anywhere.
final class Birthdays {
    struct Typed: Codable, Equatable {
        var name: String
        var month: Int
        var day: Int
    }

    private let store = EKEventStore()
    private(set) var today: [String] = []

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
        guard usesCalendar, allowed else { return }
        let start = calendar.startOfDay(for: date)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return }
        for event in store.events(matching: store.predicateForEvents(withStart: start, end: end, calendars: nil)) {
            let title = event.title ?? "A birthday"
            guard event.calendar?.type == .birthday || Birthdays.isBirthday(title), !today.contains(title) else { continue }
            today.append(title)
        }
    }

    static func isBirthday(_ title: String) -> Bool {
        ["birthday", "bday", "b-day"].contains { title.localizedCaseInsensitiveContains($0) }
    }
}
