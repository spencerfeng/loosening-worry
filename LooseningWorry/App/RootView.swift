import os
import SwiftData
import SwiftUI

struct RootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Bindable var model: RootViewModel
    @Query private var parkedWorries: [ParkedWorry]
    @State private var lock = AppLockViewModel(
        settings: LockSettings(defaults: .standard),
        authenticator: LocalDeviceAuthenticator(),
    )
    @State private var lockCover = LockCoverWindow()

    var body: some View {
        Group {
            if model.isOnboarding {
                OnboardingView(settings: ReminderSettings(defaults: .standard), scheduler: reminderScheduler) {
                    model.finishOnboarding()
                }
            } else {
                tabs
            }
        }
        .onChange(of: lock.isCovered, initial: true) { _, covered in
            lockCover.show(covered, lock: lock)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            Task { await lock.sceneChanged(to: phase, at: .now) }
        }
    }

    private var tabs: some View {
        TabView(selection: Binding(get: { model.selectedTab }, set: { model.select($0) })) {
            Tab("Home", systemImage: "house", value: .home) {
                HomeView(root: model)
            }
            Tab("Learn", systemImage: "book", value: .learn) {
                LearnView { model.openLesson($0) }
            }
            Tab("Insights", systemImage: "chart.bar", value: .insights) {
                InsightsView {
                    model.select(.log)
                } openParkedWorries: {
                    model.openParkedWorries()
                }
            }
            // Selecting this tab opens the sheet; RootViewModel never makes it the selection.
            // Keeps the system's glass look rather than the mockup's accent fill (ADR 0003).
            Tab("Log a loop", systemImage: "plus", value: AppTab.log, role: .prominent) {
                Color.clear
            }
        }
        // The selected tab, and the links and controls under it, take the link color, as in the design (ADR 0008).
        .tint(.theme(.accentText))
        .sheet(isPresented: $model.isLogSheetPresented, onDismiss: model.screenClosed) {
            LogLoopView()
        }
        // Every screen over the tabs opens here, so the reminder or a lesson's task can close one and open another.
        .fullScreenCover(item: $model.readingLesson, onDismiss: lessonClosed) { lesson in
            LessonReaderView(lesson: lesson, progress: LessonProgressStore(context: modelContext)) { task in
                model.finishLesson(then: task)
            } backToLearn: {
                model.backToLearn()
            }
        }
        .fullScreenCover(item: $model.runningTool, onDismiss: model.screenClosed) { tool in
            ToolRunView(tool: tool, sessions: SessionStore(context: modelContext))
        }
        .sheet(isPresented: $model.isCheckInPresented, onDismiss: model.screenClosed) {
            CheckInView(startingAt: model.checkInLevel) {
                model.logLoopFromCheckIn()
            }
        }
        .sheet(isPresented: $model.isSettingsPresented, onDismiss: model.screenClosed) {
            SettingsView(scheduler: reminderScheduler, lock: lock)
        }
        .fullScreenCover(isPresented: $model.isParkItPresented, onDismiss: model.screenClosed) {
            ParkItView(scheduler: reminderScheduler) {
                model.isParkItPresented = false
            } seeParkedWorries: {
                model.openParkedWorries()
            }
        }
        .sheet(isPresented: $model.isParkedWorriesPresented, onDismiss: model.screenClosed) {
            ParkedWorriesView()
        }
        .sheet(isPresented: $model.isCheckBackPresented, onDismiss: model.screenClosed) {
            CheckBackView(
                due: ParkedWorries(parkedWorries).due(now: .now),
                all: parkedWorries,
            )
        }
        // Parked, answered, moved or deleted, on any screen or on another device: the reminder may ask about
        // something different.
        .onChange(of: ParkedWorries(parkedWorries).reminderKey) {
            Task { await reminder.refresh() }
        }
        // Progress can arrive from another device while the app was away; the reminder should name the right lesson.
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                Task { await reminder.refresh() }
            }
        }
    }

    /// The reminder names the next lesson as it stands when it's scheduled.
    private var reminderScheduler: NotificationReminderScheduler {
        NotificationReminderScheduler { [modelContext] in
            do {
                return try LessonProgressStore(context: modelContext).nextLesson(in: .bundled)
            } catch {
                // Treated as a finished course: the reminder then invites a log rather than naming a lesson.
                Logger(subsystem: Bundle.main.bundleIdentifier ?? "LooseningWorry", category: "Reminder")
                    .error("Couldn't find the next lesson for the reminder: \(error)")
                return nil
            }
        } parkedWorries: { [modelContext] in
            (try? modelContext.fetch(FetchDescriptor<ParkedWorry>())) ?? []
        }
    }

    private var reminder: CourseReminder {
        CourseReminder(settings: ReminderSettings(defaults: .standard), scheduler: reminderScheduler)
    }

    /// A finished lesson moves the reminder on to the next one.
    private func lessonClosed() {
        model.screenClosed()
        Task { await reminder.refresh() }
    }
}

#if DEBUG
    #Preview {
        RootView(model: RootViewModel(onboarding: .finished))
            .modelContainer(AppModelContainer.preview)
    }
#endif
