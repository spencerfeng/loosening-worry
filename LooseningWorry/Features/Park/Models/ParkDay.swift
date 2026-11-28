import Foundation

/// How Park names a day: "Saturday", or "18 November" when a weekday alone would be ambiguous. In the calendar's own
/// time zone and locale, so what's shown matches the days the worry was parked and is due.
enum ParkDay {
    static func weekday(_ date: Date, calendar: Calendar) -> String {
        date.formatted(style(calendar).weekday(.wide))
    }

    static func date(_ date: Date, calendar: Calendar) -> String {
        date.formatted(style(calendar).day().month(.wide))
    }

    /// How a check-back day reads from today: tomorrow, a weekday within the week, or that weekday next week.
    enum Relative: Equatable {
        case tomorrow
        case weekday(String)
        case nextWeekday(String)
    }

    static func relative(_ day: Date, now: Date, calendar: Calendar) -> Relative {
        let days = days(from: now, to: day, calendar: calendar)
        let name = weekday(day, calendar: calendar)
        if days <= 1 {
            return .tomorrow
        }
        return days < 7 ? .weekday(name) : .nextWeekday(name)
    }

    /// Days from the start of `from`'s day to the start of `to`'s.
    static func days(from: Date, to: Date, calendar: Calendar) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day ?? 0
    }

    private static func style(_ calendar: Calendar) -> Date.FormatStyle {
        Date.FormatStyle(locale: calendar.locale ?? .current, calendar: calendar, timeZone: calendar.timeZone)
    }
}
