import SwiftUI

/// The next lesson, and how far through the course the person is; opens the lesson. On Home, headed "Lesson" and drawn
/// in the accent like the rest of Home, and atop Learn, headed "Up next" in the course's violet, where it sits above
/// the whole list (ADR 0008).
struct NextLessonCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    let card: HomeContent.NextLessonSummary
    var heading = Heading.lesson
    let action: () -> Void

    enum Heading {
        case lesson, upNext

        var dayColor: Theme.ColorRole {
            switch self {
            case .lesson: .textTertiary
            case .upNext: .violetStrong
            }
        }

        var buttonColor: Theme.ColorRole {
            switch self {
            case .lesson: .accentFill
            case .upNext: .violetFill
            }
        }

        /// White on the accent; on violet, the page's own color, as the violet is light in dark mode (ADR 0006).
        var arrowColor: Theme.ColorRole {
            switch self {
            case .lesson: .textOnAccent
            case .upNext: .background
            }
        }

        var progressColor: Theme.ColorRole {
            switch self {
            case .lesson: .accent
            case .upNext: .violetFill
            }
        }

        var trackColor: Theme.ColorRole {
            switch self {
            case .lesson: .surfaceSunken
            case .upNext: .violetTint
            }
        }
    }

    var body: some View {
        // The day and the reading time stack at the largest text sizes rather than crowd one line.
        let topRow = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 2))
            : AnyLayout(HStackLayout())
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                topRow {
                    Text(dayLine)
                        .fontWeight(.bold)
                        .foregroundStyle(.theme(heading.dayColor))
                    if !dynamicTypeSize.isAccessibilitySize {
                        Spacer()
                    }
                    Text(LocalizedStringResource(
                        "home.lesson.minutes",
                        defaultValue: "\(card.lesson.minutes) min read",
                    ))
                    .foregroundStyle(.theme(.textTertiary))
                }
                .font(.theme(.footnote))
                HStack(spacing: 12) {
                    Text(card.lesson.title)
                        .font(.theme(.title3))
                        .foregroundStyle(.theme(.textPrimary))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "arrow.right")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.theme(heading.arrowColor))
                        .frame(width: 40, height: 40)
                        .background(.theme(heading.buttonColor), in: .circle)
                        .accessibilityHidden(true)
                }
                ProgressView(value: Double(card.daysCompleted), total: Double(max(card.totalDays, 1)))
                    .progressViewStyle(CourseProgressStyle(fill: heading.progressColor, track: heading.trackColor))
                    .accessibilityLabel(Text(LocalizedStringResource(
                        "home.lesson.progress",
                        defaultValue: "\(card.daysCompleted) of \(card.totalDays) lessons done",
                    )))
            }
            .padding(.vertical, 16)
            .padding(.horizontal, 18)
            .cardSurface(cornerRadius: 22)
            .contentShape(.rect(cornerRadius: 22))
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(LocalizedStringResource("home.lesson.hint", defaultValue: "Opens the lesson")))
    }

    private var dayLine: LocalizedStringResource {
        switch heading {
        case .lesson:
            LocalizedStringResource(
                "home.lesson.day",
                defaultValue: "Lesson · Day \(card.lesson.day) of \(card.totalDays)",
            )
        case .upNext:
            LocalizedStringResource(
                "learn.upNext",
                defaultValue: "Up next · Day \(card.lesson.day) of \(card.totalDays)",
            )
        }
    }
}

/// The course's progress as a thin bar, violet unless told otherwise.
struct CourseProgressStyle: ProgressViewStyle {
    var fill = Theme.ColorRole.violetFill
    var track = Theme.ColorRole.violetTint

    func makeBody(configuration: Configuration) -> some View {
        Capsule()
            .fill(.theme(track))
            .frame(height: 6)
            .overlay(alignment: .leading) {
                GeometryReader { proxy in
                    Capsule()
                        .fill(.theme(fill))
                        .frame(width: proxy.size.width * (configuration.fractionCompleted ?? 0))
                }
            }
    }
}
