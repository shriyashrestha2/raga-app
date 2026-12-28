import Foundation

/// A calendar day with no time attached (due dates, deadlines, event days).
///
/// The backend stores these as midnight UTC, which is the evening before in
/// US time zones. Decoding turns that into local midnight of the *same* day,
/// so display, day comparisons and date pickers all just work. Send values
/// back with `Date.dateOnlyString`.
@propertyWrapper
struct DateOnly: Codable {
    var wrappedValue: Date

    init(wrappedValue: Date) { self.wrappedValue = wrappedValue }

    init(from decoder: Decoder) throws {
        wrappedValue = try decoder.singleValueContainer().decode(Date.self).localDayFromUTC
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue.dateOnlyString)
    }
}

@propertyWrapper
struct OptionalDateOnly: Codable {
    var wrappedValue: Date?

    init(wrappedValue: Date?) { self.wrappedValue = wrappedValue }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        wrappedValue = container.decodeNil() ? nil : try container.decode(Date.self).localDayFromUTC
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(wrappedValue?.dateOnlyString)
    }
}

extension Date {
    private static let utcCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    fileprivate var localDayFromUTC: Date {
        let day = Self.utcCalendar.dateComponents([.year, .month, .day], from: self)
        return Calendar(identifier: .gregorian).date(from: day) ?? self
    }

    /// The local calendar day as midnight UTC, the backend's date-only format.
    var dateOnlyString: String {
        let day = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: self)
        return ISO8601DateFormatter().string(from: Self.utcCalendar.date(from: day) ?? self)
    }
}
