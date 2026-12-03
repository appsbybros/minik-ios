import Foundation

// AndroidKit additions used by the Android 6b21d6b My progress graphs (model/ProgressTrend.periodStart / periodEnd):
// java.util.Calendar.set(field, value) and add(field, amount) on ACalendar (a GregorianCalendar in its time zone).

// MARK: - java.util.Calendar.set / add

extension ACalendar {
    /// A Gregorian Foundation calendar in this calendar's time zone (ACalendar's own one is private to AJava.swift).
    private var logicGregorian: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone.timeZone
        return cal
    }

    /// The whole seconds of [timeInMillis] as a Foundation date (exact in Double) and the milliseconds left over.
    private var logicSplit: (date: Date, millis: Int64) {
        let millis = floorMod(timeInMillis, 1000)
        return (Date(timeIntervalSince1970: Double((timeInMillis - millis) / 1000)), millis)
    }

    private static func logicMs(_ date: Date, _ millis: Int64) -> Int64 {
        return Int64(date.timeIntervalSince1970.rounded()) * 1000 + millis
    }

    /**
     * `Calendar.set(field, value)` for YEAR, MONTH, DAY_OF_MONTH, HOUR_OF_DAY, MINUTE, SECOND and MILLISECOND. Java
     * recomputes the time lazily, on the next get; here it is recomputed at once, which gives the same time for every
     * sequence the app uses (a wall-clock time that exists in the zone). Out-of-range values roll over leniently.
     */
    func set(_ field: Int, _ value: Int) {
        let cal = logicGregorian
        let (date, oldMillis) = logicSplit
        var c = cal.dateComponents([.era, .year, .month, .day, .hour, .minute, .second], from: date)
        var millis = oldMillis
        switch field {
        case ACalendar.YEAR: c.year = value
        case ACalendar.MONTH: c.month = value + 1
        case ACalendar.DAY_OF_MONTH: c.day = value
        case ACalendar.HOUR_OF_DAY: c.hour = value
        case ACalendar.MINUTE: c.minute = value
        case ACalendar.SECOND: c.second = value
        case ACalendar.MILLISECOND: millis = Int64(value)
        default: preconditionFailure("ACalendar.set: field \(field) is not ported")
        }
        guard let rebuilt = cal.date(from: c) else { return }
        timeInMillis = ACalendar.logicMs(rebuilt, millis)
    }

    /**
     * `Calendar.add(field, amount)`: YEAR, MONTH and DAY_OF_MONTH keep the wall-clock time (a month added to the 31st
     * ends on the last day of a shorter month, as GregorianCalendar); HOUR_OF_DAY, MINUTE, SECOND and MILLISECOND add
     * that many milliseconds.
     */
    func add(_ field: Int, _ amount: Int) {
        let component: Calendar.Component
        switch field {
        case ACalendar.YEAR: component = .year
        case ACalendar.MONTH: component = .month
        case ACalendar.DAY_OF_MONTH: component = .day
        case ACalendar.HOUR_OF_DAY, ACalendar.HOUR: timeInMillis += Int64(amount) * 3_600_000; return
        case ACalendar.MINUTE: timeInMillis += Int64(amount) * 60_000; return
        case ACalendar.SECOND: timeInMillis += Int64(amount) * 1000; return
        case ACalendar.MILLISECOND: timeInMillis += Int64(amount); return
        default: preconditionFailure("ACalendar.add: field \(field) is not ported")
        }
        if amount == 0 { return }
        let (date, millis) = logicSplit
        guard let moved = logicGregorian.date(byAdding: component, value: amount, to: date) else { return }
        timeInMillis = ACalendar.logicMs(moved, millis)
    }
}
