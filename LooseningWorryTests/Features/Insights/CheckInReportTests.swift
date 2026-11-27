import Foundation
@testable import LooseningWorry
import Testing

struct CheckInReportTests {
    /// Weeks start on Monday here, as in Australia; the report follows the person's own calendar.
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Australia/Sydney") ?? .gmt
        calendar.firstWeekday = 2
        return calendar
    }()

    /// Wednesday 28 October 2026, 3 pm.
    var now: Date {
        date(day: 28, hour: 15)
    }

    func date(day: Int, hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 10, day: day, hour: hour)) ?? .distantPast
    }

    func checkIn(
        _ pleasantness: Pleasantness,
        _ feelings: [Feeling] = [],
        areas: [CheckInArea] = [],
        at createdAt: Date? = nil,
    ) -> CheckIn {
        let checkIn = CheckIn(CheckInAnswer(pleasantness: pleasantness, feelings: feelings, areas: areas))
        checkIn.createdAt = createdAt ?? date(day: 27, hour: 9)
        return checkIn
    }

    func report(_ checkIns: [CheckIn], period: InsightsPeriod = .thisWeek) -> CheckInReport {
        CheckInReport(checkIns: checkIns, period: period, now: now, calendar: calendar)
    }

    @Test
    func `only check-ins in the period, up to now, count`() {
        let checkIns = [
            checkIn(.unpleasant, at: date(day: 26, hour: 8)),
            checkIn(.pleasant, at: date(day: 28, hour: 14)),
            checkIn(.neutral, at: date(day: 25, hour: 23)), // last Sunday: last week
            checkIn(.neutral, at: date(day: 28, hour: 16)), // later today: not yet
        ]

        #expect(report(checkIns).total == 2)
        #expect(report(checkIns, period: .lastFourWeeks).total == 3)
    }

    /// One or two check-ins say little, so the cards wait for five, as "Most loops start…" does.
    @Test
    func `the cards wait for five check-ins`() {
        let four = Array(repeating: Pleasantness.neutral, count: 4).map { checkIn($0) }

        #expect(!report(four).hasEnough)
        #expect(report(four + [checkIn(.pleasant)]).hasEnough)
    }

    /// The two levels on each side of okay count as that side.
    @Test
    func `how the check-ins felt is counted by side`() {
        let checkIns = [Pleasantness.veryUnpleasant, .unpleasant, .unpleasant, .neutral, .pleasant]
            .map { checkIn($0) }

        let felt = report(checkIns).felt

        #expect(felt == CheckInReport.Felt(unpleasant: 3, neutral: 1, pleasant: 1))
    }

    @Test
    func `the words named most come first, five at most, ties alphabetical`() {
        let checkIns = [
            checkIn(.unpleasant, [.worried, .anxious, .drained]),
            checkIn(.unpleasant, [.anxious, .stressed]),
            checkIn(.unpleasant, [.anxious, .worried]),
            checkIn(.pleasant, [.calm, .content]),
            checkIn(.neutral, [.calm, .indifferent]),
        ]

        let named = report(checkIns).namedFeelings

        #expect(named.map(\.feeling) == [.anxious, .calm, .worried, .content, .drained])
        #expect(named.map(\.count) == [3, 2, 2, 1, 1])
    }

    /// "Work: 3 of 4 check-ins", out of every unpleasant check-in, those with no area too.
    @Test
    func `what weighs on you: areas on unpleasant check-ins, most first, three at most`() {
        let checkIns = [
            checkIn(.unpleasant, areas: [.work, .money]),
            checkIn(.veryUnpleasant, areas: [.work, .family]),
            checkIn(.unpleasant, areas: [.work, .health, .money]),
            checkIn(.unpleasant),
            checkIn(.pleasant, areas: [.friends]),
        ]

        let weighs = report(checkIns).weighs

        #expect(weighs.map(\.area) == [.work, .money, .family])
        #expect(weighs.map(\.share.count) == [3, 2, 1])
        #expect(weighs.allSatisfy { $0.share.total == 4 })
    }

    /// Neutral check-ins neither weigh nor lift, so their areas count on neither side.
    @Test
    func `what lifts you: areas on pleasant check-ins, neutral ones on neither side`() {
        let checkIns = [
            checkIn(.pleasant, areas: [.friends]),
            checkIn(.veryPleasant, areas: [.friends, .health]),
            checkIn(.neutral, areas: [.work, .friends]),
        ]

        let report = report(checkIns)

        #expect(report.lifts == [
            CheckInReport.AreaShare(area: .friends, share: Share(count: 2, total: 2)),
            CheckInReport.AreaShare(area: .health, share: Share(count: 1, total: 2)),
        ])
        #expect(report.weighs.isEmpty)
    }

    /// "check-in" is a plural written by hand in the catalog, so only the catalog can give the singular.
    @Test(arguments: [(1, "1 check-in this week"), (16, "16 check-ins this week")])
    func `the total says check-in or check-ins`(count: Int, line: String) {
        let checkIns = Array(repeating: Pleasantness.neutral, count: count).map { checkIn($0) }

        #expect(String(localized: report(checkIns).totalLine) == line)
    }

    @Test(arguments: [(1, 1, "1 of 1 check-in"), (3, 7, "3 of 7 check-ins")])
    func `an area's line counts out of its side's check-ins`(count: Int, total: Int, line: String) {
        let share = CheckInReport.AreaShare(area: .work, share: Share(count: count, total: total))

        #expect(String(localized: share.line) == line)
    }

    /// A check-in from a newer version can hold a level this one doesn't know. Counting it in the total but on no side
    /// would leave the bar short and the sides adding up to less than the total, so it's left out.
    @Test
    func `a check-in this version can't place on a side is left out`() {
        let unknown = checkIn(.neutral)
        unknown.pleasantnessID = "addedLater"

        let report = report([checkIn(.pleasant), unknown])

        #expect(report.total == 1)
        #expect(report.felt == CheckInReport.Felt(unpleasant: 0, neutral: 0, pleasant: 1))
    }

    @Test
    func `areas picked as often are listed alphabetically`() {
        let checkIns = [checkIn(.pleasant, areas: [.money, .family, .work])]

        #expect(report(checkIns).lifts.map(\.area) == [.family, .money, .work])
    }
}
