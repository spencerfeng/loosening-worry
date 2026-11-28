import SwiftData
import SwiftUI

/// Home: a greeting, a way into the logger, a check-in, today's lesson, the quick tools and a line about the week.
struct HomeView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Query private var loops: [Loop]
    @Query private var sessions: [ToolSession]
    @Query private var lessonProgress: [LessonProgress]
    @Query private var checkIns: [CheckIn]
    @Query private var parkedWorries: [ParkedWorry]

    /// Opens the logger, other tabs, a check-in, lessons, tools and Settings.
    let root: RootViewModel

    var body: some View {
        // Redrawn each minute, so the date, the greeting and the week roll over while Home stays open.
        TimelineView(.everyMinute) { context in
            content(now: context.date)
        }
        .background(.theme(.background))
    }

    private var settingsButton: some View {
        SettingsButton { root.openSettings() }
    }

    private func content(now: Date) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Theme.Spacing.section) {
                // At accessibility sizes the greeting needs the full width, so Settings moves above it.
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: Theme.Spacing.item) {
                        settingsButton
                        HomeHeader(now: now)
                    }
                } else {
                    HStack(alignment: .center, spacing: 12) {
                        HomeHeader(now: now)
                        Spacer(minLength: 0)
                        settingsButton
                    }
                }
                LogBanner { root.select(.log) }
                // Up to the actual time, like the week line below: a check-in just saved is later than the timeline's
                // minute, and would otherwise not show until the next one.
                CheckInCard(last: HomeContent.lastCheckInToday(checkIns, now: .now, calendar: .current)) {
                    root.openCheckIn(at: $0)
                }
                let lesson = HomeContent.nextLesson(progress: lessonProgress, catalog: .bundled)
                // Shown only when a check-back is due or a step is open.
                let worries = ParkedWorries(parkedWorries)
                let parkCard = worries.homeCard(now: .now)
                if lesson != nil || parkCard != nil {
                    VStack(alignment: .leading, spacing: Theme.Spacing.heading) {
                        Text(LocalizedStringResource("home.forYou", defaultValue: "For you today"))
                            .font(.theme(.title3))
                            .foregroundStyle(.theme(.textPrimary))
                            .accessibilityAddTraits(.isHeader)
                        VStack(spacing: Theme.Spacing.item) {
                            if let parkCard {
                                ParkCard(card: parkCard, firstDue: worries.due(now: .now).first) {
                                    if case .checkBack = parkCard {
                                        root.openCheckBack()
                                    } else {
                                        root.openParkedWorries()
                                    }
                                }
                            }
                            if let lesson {
                                NextLessonCard(card: lesson) { root.openLesson(lesson.lesson) }
                            }
                        }
                    }
                }
                QuickToolsGrid { root.openTool($0) } parkIt: { root.openParkIt() }
                // Counted up to the actual time, not the timeline's minute, which can be up to a minute behind: a
                // loop or tool saved since that minute began would otherwise be left out until the next one.
                WeekLine(week: HomeContent.thisWeek(loops: loops, sessions: sessions, now: .now, calendar: .current)) {
                    root.select(.insights)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 16)
        }
    }
}

private struct HomeHeader: View {
    let now: Date

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(now, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.theme(.subheadline))
                .foregroundStyle(.theme(.textTertiary))
            Text(greeting)
                .font(.theme(.title))
                .foregroundStyle(.theme(.textPrimary))
                .accessibilityAddTraits(.isHeader)
        }
        .accessibilityElement(children: .combine)
    }

    private var greeting: LocalizedStringResource {
        switch HomeContent.greeting(at: now, calendar: .current) {
        case .morning: LocalizedStringResource("home.greeting.morning", defaultValue: "Good\nmorning")
        case .afternoon: LocalizedStringResource("home.greeting.afternoon", defaultValue: "Good\nafternoon")
        case .evening: LocalizedStringResource("home.greeting.evening", defaultValue: "Good\nevening")
        }
    }
}

/// Opens Settings: an icon-only round gear, named for VoiceOver.
private struct SettingsButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "gearshape")
                .font(.theme(.callout))
                .fontWeight(.semibold)
                .foregroundStyle(.theme(.textSecondary))
                // Padding rather than a fixed size, so the circle grows with the gear at large text sizes.
                .padding(11)
                .frame(minWidth: 44, minHeight: 44)
                .background(.theme(.surface), in: .circle)
                .overlay { Circle().strokeBorder(.theme(.border)) }
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(LocalizedStringResource("home.settings", defaultValue: "Settings")))
    }
}

/// "Feeling it now?": the quickest way into the logger from Home.
private struct LogBanner: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let action: () -> Void

    var body: some View {
        // At the largest text sizes the button moves under the words, so neither gets squeezed.
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringResource("home.banner.title", defaultValue: "Feeling it now?"))
                    .font(.theme(.headline))
                Text(LocalizedStringResource(
                    "home.banner.choose",
                    defaultValue: "Log what set you off, then choose what to do",
                ))
                .font(.theme(.caption))
            }
            .foregroundStyle(.theme(.accentOnTint))
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: action) {
                HStack(spacing: 6) {
                    Image(systemName: "plus")
                        .fontWeight(.semibold)
                        .accessibilityHidden(true)
                    Text("Log a loop")
                }
                .font(.theme(.callout))
                .foregroundStyle(.theme(.textOnAccent))
                .padding(.leading, 12)
                .padding(.trailing, 16)
                .frame(minHeight: 44)
                .background(.theme(.accentFill), in: .capsule)
                .contentShape(.capsule)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 14)
        .padding(.leading, 18)
        .padding(.trailing, 14)
        .background(.theme(.accentTint), in: .rect(cornerRadius: 20))
    }
}

/// "How are you right now?": a button for each level, each opening a check-in at it, and when today's last one was.
private struct CheckInCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let last: HomeContent.LastCheckIn?
    let checkIn: (Pleasantness) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    title
                    Spacer(minLength: 0)
                    lastLine
                }
                VStack(alignment: .leading, spacing: 2) {
                    title
                    lastLine
                }
            }
            .padding(.horizontal, 2)
            // Stacked at the largest text sizes, each dot beside its name, so the names aren't cut off.
            let isStacked = dynamicTypeSize.isAccessibilitySize
            let layout = isStacked ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
            layout {
                ForEach(Pleasantness.allCases, id: \.self) { level in
                    LevelButton(level: level, isStacked: isStacked) { checkIn(level) }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text(LocalizedStringResource(
                "home.checkIn.group",
                defaultValue: "Check in: how are you right now",
            )))
        }
        .padding(.horizontal, 14)
        .padding(.top, 14)
        .padding(.bottom, 12)
        .cardSurface(cornerRadius: 20)
    }

    private var title: some View {
        Text(LocalizedStringResource("home.checkIn.question", defaultValue: "How are you right now?"))
            .font(.theme(.headline))
            .foregroundStyle(.theme(.textPrimary))
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private var lastLine: some View {
        if let last {
            let level = String(localized: last.pleasantness.label)
            let time = last.time.formatted(date: .omitted, time: .shortened)
            Text(LocalizedStringResource("home.checkIn.last", defaultValue: "Last: \(level) · \(time)"))
                .font(.theme(.caption))
                .foregroundStyle(.theme(.textTertiary))
        }
    }
}

/// One level on Home's check-in card: its dot over its name, or beside it when the levels are stacked.
private struct LevelButton: View {
    let level: Pleasantness
    let isStacked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            let layout = isStacked ? AnyLayout(HStackLayout(spacing: 10)) : AnyLayout(VStackLayout(spacing: 5))
            layout {
                LevelMark(level: level, size: .small)
                    .frame(width: 22, height: 22)
                Text(level.label)
                    .font(.theme(.footnote))
                    .foregroundStyle(.theme(.textSecondary))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(.horizontal, isStacked ? 14 : 0)
            .frame(maxWidth: .infinity, minHeight: isStacked ? 52 : 60, alignment: isStacked ? .leading : .center)
            .background(.theme(.surfaceSunken), in: .rect(cornerRadius: 14))
            .contentShape(.rect(cornerRadius: 14))
        }
        .buttonStyle(.plain)
        // Read by what the level means, as on the design; Voice Control still answers to the name on the button.
        .accessibilityLabel(Text(LocalizedStringResource(
            "home.checkIn.level",
            defaultValue: "Check in: \(String(localized: level.spokenName))",
        )))
        .accessibilityInputLabels([Text(level.label)])
    }
}

/// The four tools, then Park a worry; each tile starts its tool.
private struct QuickToolsGrid: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let start: (QuickTool) -> Void
    let parkIt: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.Spacing.heading) {
            VStack(alignment: .leading, spacing: 2) {
                Text(LocalizedStringResource("home.tools.title", defaultValue: "Quick tools"))
                    .font(.theme(.title3))
                    .foregroundStyle(.theme(.textPrimary))
                    .accessibilityAddTraits(.isHeader)
                Text(LocalizedStringResource("home.tools.detail", defaultValue: "Use one anytime worry shows up"))
                    .font(.theme(.caption))
                    .foregroundStyle(.theme(.textTertiary))
            }
            // One column at the largest text sizes, so the names aren't cut off.
            let columnCount = dynamicTypeSize.isAccessibilitySize ? 1 : 2
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: Theme.Spacing.item), count: columnCount),
                spacing: Theme.Spacing.item,
            ) {
                ForEach(QuickTool.allCases) { tool in
                    ToolTile(tool: tool) { start(tool) }
                }
                // Not a timed tool, so it comes after the four.
                ParkTile(action: parkIt)
            }
        }
    }
}

private struct ToolTile: View {
    let tool: QuickTool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            label
        }
        .buttonStyle(.plain)
    }

    private var label: some View {
        HStack(spacing: 10) {
            ToolBadge(tool: tool, style: .neutral)
            Text(tool.name)
                .font(.theme(.subheadline))
                .foregroundStyle(.theme(.textPrimary))
            Spacer(minLength: 0)
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .frame(minHeight: 58)
        .cardSurface(cornerRadius: 18)
        .contentShape(.rect(cornerRadius: 18))
    }
}

/// Park a worry: set one down to check back on, or turn it into a step.
private struct ParkTile: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: "bookmark")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.theme(.textSecondary))
                    .frame(width: 36, height: 36)
                    .background(.theme(.surfaceSunken), in: .rect(cornerRadius: 12))
                    .accessibilityHidden(true)
                Text(LocalizedStringResource("home.tools.park", defaultValue: "Park a worry"))
                    .font(.theme(.subheadline))
                    .foregroundStyle(.theme(.textPrimary))
                Spacer(minLength: 0)
            }
            .padding(.vertical, 10)
            .padding(.horizontal, 12)
            .frame(minHeight: 58)
            .cardSurface(cornerRadius: 18)
            .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}

/// "1 worry to check back on", with the oldest one's words, or "2 next steps". Shown only when one is due or open.
private struct ParkCard: View {
    let card: ParkedWorries.HomeCard
    let firstDue: ParkedWorry?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: "bookmark")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.theme(.accentText))
                    .frame(width: 40, height: 40)
                    .background(.theme(.accentTint), in: .rect(cornerRadius: 12))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.theme(.headline))
                        .foregroundStyle(.theme(.textPrimary))
                    if case .checkBack = card, let firstDue {
                        Text(verbatim: "“\(firstDue.text)”")
                            .font(.theme(.caption))
                            .foregroundStyle(.theme(.textTertiary))
                            .lineLimit(2)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.theme(.textTertiary))
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 12)
            .padding(.leading, 12)
            .padding(.trailing, 14)
            .frame(minHeight: 64)
            .cardSurface(cornerRadius: 18)
            .contentShape(.rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private var title: LocalizedStringResource {
        switch card {
        case let .checkBack(count):
            LocalizedStringResource(
                "home.park.checkBack",
                defaultValue: "^[\(count) worry](inflect: true) to check back on",
            )
        case let .nextSteps(count):
            LocalizedStringResource("home.park.steps", defaultValue: "^[\(count) next step](inflect: true)")
        }
    }
}

/// "This week: 9 loops noticed · 6 tools used". Opens Insights.
private struct WeekLine: View {
    let week: HomeContent.WeekSummary
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Text(sentence)
                    .font(.theme(.body))
                    .foregroundStyle(.theme(.textSecondary))
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.theme(.textTertiary))
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 4)
            .padding(.horizontal, 2)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(LocalizedStringResource("home.week.hint", defaultValue: "Opens Insights")))
    }

    /// The counts are the strong run, so translators keep them together and in the right place.
    private var sentence: AttributedString {
        let loops = String(localized: LocalizedStringResource(
            "home.week.loops",
            defaultValue: "\(week.loops) loops noticed",
        ))
        let tools = String(localized: LocalizedStringResource(
            "home.week.tools",
            defaultValue: "\(week.tools) tools used",
        ))
        return AttributedString(localized: LocalizedStringResource(
            "home.week",
            defaultValue: "This week: **\(loops) · \(tools)**",
        ))
        .restylingEmphasis(font: .theme(.callout), color: .theme(.textPrimary))
    }
}

#if DEBUG
    #Preview {
        HomeView(root: RootViewModel(onboarding: .finished))
            .modelContainer(AppModelContainer.preview)
    }
#endif
