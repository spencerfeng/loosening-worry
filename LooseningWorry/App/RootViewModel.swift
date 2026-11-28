import Observation

enum AppTab: Hashable {
    case home, learn, insights
    /// An action, not a destination: `RootViewModel` never makes it the selection.
    case log
}

/// The tab bar and the one screen iOS shows over it at a time: the logger, a check-in, a lesson, a tool, Settings, or
/// Park it's screens.
@Observable @MainActor
final class RootViewModel {
    /// Onboarding shows instead of the tabs until this device has been through it once.
    private(set) var isOnboarding: Bool
    private(set) var selectedTab: AppTab = .home
    var isLogSheetPresented = false
    var isCheckInPresented = false
    /// The level a check-in starts at, picked on Home's check-in card; `nil` to start with none.
    private(set) var checkInLevel: Pleasantness?
    /// The lesson open in the reader, over whichever tab it was opened from.
    var readingLesson: Lesson?
    var runningTool: QuickTool?
    var isSettingsPresented = false
    /// Park a worry, opened as a tool.
    var isParkItPresented = false
    /// The Parked worries screen.
    var isParkedWorriesPresented = false
    /// "How did it turn out?" for the worries due.
    var isCheckBackPresented = false
    /// What opens once the screen showing now has closed; iOS ignores a new screen while another is still going.
    private var next: Next?

    private let onboarding: OnboardingRecord

    init(onboarding: OnboardingRecord = .standard) {
        self.onboarding = onboarding
        isOnboarding = !onboarding.isFinished
    }

    /// Onboarding ends on Home, where the next lesson, Day 1 for someone new, sits at the top.
    func finishOnboarding() {
        onboarding.isFinished = true
        selectedTab = .home
        isOnboarding = false
    }

    private enum Next {
        case logger
        case checkIn(Pleasantness?)
        case lesson(Lesson)
        case task(LessonAction)
        case checkBack
        case parkIt
        case parkedWorries
    }

    /// Log is an action, not a destination: it opens the sheet over whichever tab is showing. It can come from the
    /// daily reminder while anything is open.
    func select(_ tab: AppTab) {
        if tab == .log {
            show(.logger)
        } else {
            selectedTab = tab
        }
    }

    /// Tapping the daily reminder opens the lesson it names, or a check-in once the course is done, over any tab.
    /// During onboarding there are no tabs to open it over, so the tap only brings the app forward.
    /// A reminder that asks about parked worries, or a check-back's own notification, opens the check-back.
    func openNotification(identifier: String, lessonDay: Int?, checkBack: Bool = false) {
        let isReminder = identifier == ReminderNotification.identifier
        let isCheckBack = identifier.hasPrefix(CheckBackNotifications.identifierPrefix)
        guard isReminder || isCheckBack, !isOnboarding else { return }
        if checkBack || isCheckBack {
            show(.checkBack)
        } else if let lessonDay, let lesson = LessonCatalog.bundled.lesson(day: lessonDay) {
            show(.lesson(lesson))
        } else {
            show(.checkIn(nil))
        }
    }

    /// Opens a check-in over whichever tab is showing, closing any other screen first, starting at `level` if one
    /// was picked on Home.
    func openCheckIn(at level: Pleasantness? = nil) {
        show(.checkIn(level))
    }

    /// The check-in's "Log it": closes the check-in; the logger opens in `screenClosed()` once it has gone.
    func logLoopFromCheckIn() {
        guard isCheckInPresented else { return }
        next = .logger
        isCheckInPresented = false
    }

    func openLesson(_ lesson: Lesson) {
        readingLesson = lesson
    }

    func openTool(_ tool: QuickTool) {
        runningTool = tool
    }

    func openSettings() {
        isSettingsPresented = true
    }

    func openParkIt() {
        show(.parkIt)
    }

    /// Opens Parked worries, closing what's showing first, as Park a worry's done screen does.
    func openParkedWorries() {
        show(.parkedWorries)
    }

    func openCheckBack() {
        show(.checkBack)
    }

    /// Closes the reader; `task`, if any, opens in `screenClosed()` once it has gone.
    func finishLesson(then task: LessonAction?) {
        next = task.map(Next.task)
        readingLesson = nil
    }

    /// The done screen's way out: closes the reader onto the course.
    func backToLearn() {
        next = nil
        readingLesson = nil
        selectedTab = .learn
    }

    /// A screen over the tabs has finished closing: opens whatever was waiting for it.
    func screenClosed() {
        guard let waiting = next, !isShowingScreen else { return }
        next = nil
        open(waiting)
    }

    private var isShowingScreen: Bool {
        isLogSheetPresented || isCheckInPresented || readingLesson != nil || runningTool != nil ||
            isSettingsPresented || isParkItPresented || isParkedWorriesPresented || isCheckBackPresented
    }

    /// Opens `screen` now, or closes what's showing and opens it once that has gone. Anything already waiting, such
    /// as a finished lesson's task, is dropped.
    private func show(_ screen: Next) {
        if isShowingScreen {
            isLogSheetPresented = false
            isCheckInPresented = false
            readingLesson = nil
            runningTool = nil
            isSettingsPresented = false
            isParkItPresented = false
            isParkedWorriesPresented = false
            isCheckBackPresented = false
            next = screen
        } else {
            next = nil
            open(screen)
        }
    }

    private func open(_ screen: Next) {
        switch screen {
        case .logger: isLogSheetPresented = true
        case let .checkIn(level):
            checkInLevel = level
            isCheckInPresented = true
        case let .lesson(lesson): openLesson(lesson)
        case .task(.logLoop): isLogSheetPresented = true
        case .task(.openInsights): selectedTab = .insights
        case let .task(.tool(tool)): openTool(tool)
        case .task(.openSettings): openSettings()
        case .checkBack: isCheckBackPresented = true
        case .parkIt: isParkItPresented = true
        case .parkedWorries: isParkedWorriesPresented = true
        }
    }
}
