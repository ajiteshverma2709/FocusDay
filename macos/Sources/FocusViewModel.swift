import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
final class FocusViewModel: ObservableObject {
    @Published var state: PersistedState
    @Published var activeTaskTitle: String?

    // Timer State
    @Published var timerMode: TimerMode = .pomodoro
    @Published var pomodoroPhase: PomodoroPhase = .focus
    @Published var countdownMinutes: Int = 30

    @Published var remainingSeconds: Int = 25 * 60
    @Published var totalPhaseSeconds: Int = 25 * 60
    @Published var elapsedStopwatchSeconds: Int = 0
    @Published var isTimerRunning: Bool = false

    // New Task Draft
    @Published var newTaskTime: String = ""
    @Published var newTaskTitle: String = ""
    @Published var newTaskCategory: String = "1. Focus"
    @Published var newTaskMinutesText: String = ""
    @Published var isEditingGoalTitle: Bool = false

    // Flip Clock Screensaver Mode
    @Published var isFlipClockActive: Bool = false
    @Published var currentDate: Date = Date()

    private var ticker: AnyCancellable?
    private let stateURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("FocusDay", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.stateURL = dir.appendingPathComponent("state.json")

        if let data = try? Data(contentsOf: stateURL),
           let decoded = try? JSONDecoder().decode(PersistedState.self, from: data) {
            self.state = decoded
        } else {
            var initial = PersistedState()
            initial.lastActiveDateKey = Self.todayKey()
            self.state = initial
        }

        checkAndPerformDailyResetIfNeeded()
        resetTimerForCurrentMode()
        applyAudio()
        startTicker()
    }

    // MARK: - Persistence & Daily Reset

    static func todayKey() -> String {
        let f = DateFormatter()
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: Date())
    }

    func save() {
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: stateURL, options: .atomic)
        }
    }

    func checkAndPerformDailyResetIfNeeded() {
        let today = Self.todayKey()
        if state.lastActiveDateKey.isEmpty {
            state.lastActiveDateKey = today
            save()
            return
        }
        guard state.lastActiveDateKey != today else { return }
        advanceToNewDay(dateKey: today)
    }

    func startNewDayManually() {
        advanceToNewDay(dateKey: Self.todayKey())
    }

    func stepBackOneDay() {
        guard state.dayNumber > 1 else { return }
        state.dayNumber -= 1
        if !state.history.isEmpty {
            state.history.removeLast()
        }
        state.streakCount = max(0, state.streakCount - 1)
        save()
    }

    func resetToDayOne(clearHistory: Bool) {
        state.dayNumber = 1
        state.streakCount = 0
        state.todayStudyMinutes = 0
        state.pomodorosCompletedToday = 0
        state.lastActiveDateKey = Self.todayKey()
        for idx in state.tasks.indices {
            state.tasks[idx].isCompleted = false
        }
        if clearHistory {
            state.history.removeAll()
        }
        resetTimerForCurrentMode()
        save()
    }

    func setPomodoroPreset(focus: Int, shortBreak: Int, longBreak: Int) {
        state.focusMinutesSetting = focus
        state.shortBreakMinutesSetting = shortBreak
        state.longBreakMinutesSetting = longBreak
        save()
        if timerMode == .pomodoro {
            resetTimerForCurrentMode()
        }
    }

    private func advanceToNewDay(dateKey: String) {
        let completed = state.tasks.filter(\.isCompleted).count
        let total = state.tasks.count
        let record = DayRecord(
            dateKey: state.lastActiveDateKey.isEmpty ? dateKey : state.lastActiveDateKey,
            dayNumber: state.dayNumber,
            completedCount: completed,
            totalCount: total,
            studyMinutes: state.todayStudyMinutes
        )
        state.history.append(record)
        if state.history.count > 30 {
            state.history.removeFirst(state.history.count - 30)
        }

        if completed > 0 {
            state.streakCount += 1
        } else {
            state.streakCount = 0
        }

        state.dayNumber += 1
        state.lastActiveDateKey = dateKey
        state.todayStudyMinutes = 0
        state.pomodorosCompletedToday = 0
        for idx in state.tasks.indices {
            state.tasks[idx].isCompleted = false
        }
        save()
    }

    // MARK: - Tasks

    var groupedCategories: [String] {
        var seen = Set<String>()
        var ordered: [String] = []
        for t in state.tasks {
            if seen.insert(t.category).inserted {
                ordered.append(t.category)
            }
        }
        return ordered
    }

    var completedTasksCount: Int {
        state.tasks.filter(\.isCompleted).count
    }

    var completionProgress: Double {
        guard !state.tasks.isEmpty else { return 0 }
        return Double(completedTasksCount) / Double(state.tasks.count)
    }

    func toggleTask(_ id: UUID) {
        guard let idx = state.tasks.firstIndex(where: { $0.id == id }) else { return }
        state.tasks[idx].isCompleted.toggle()
        save()
    }

    func addTask() {
        let trimmed = newTaskTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let timeStr = newTaskTime.trimmingCharacters(in: .whitespacesAndNewlines)
        let cat = newTaskCategory.trimmingCharacters(in: .whitespacesAndNewlines)
        let mins = Int(newTaskMinutesText.trimmingCharacters(in: .whitespacesAndNewlines))
        let task = RoutineTask(
            scheduledTime: timeStr.isEmpty ? nil : timeStr,
            title: trimmed,
            category: cat.isEmpty ? "1. Focus" : cat,
            durationMinutes: (mins ?? 0) > 0 ? mins : nil
        )
        state.tasks.append(task)
        newTaskTime = ""
        newTaskTitle = ""
        newTaskMinutesText = ""
        save()
    }

    func deleteTask(_ id: UUID) {
        state.tasks.removeAll { $0.id == id }
        save()
    }

    func startTimerForTask(_ task: RoutineTask) {
        activeTaskTitle = task.title
        if let mins = task.durationMinutes, mins > 0 {
            timerMode = .countdown
            countdownMinutes = mins
            remainingSeconds = mins * 60
            totalPhaseSeconds = mins * 60
        } else {
            timerMode = .pomodoro
            pomodoroPhase = .focus
            remainingSeconds = state.focusMinutesSetting * 60
            totalPhaseSeconds = state.focusMinutesSetting * 60
        }
        isTimerRunning = true
    }

    // MARK: - Timer Engine

    private func startTicker() {
        ticker?.cancel()
        ticker = Timer.publish(every: 1.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.onTick()
            }
    }

    private func onTick() {
        currentDate = Date()

        // Periodic midnight check
        checkAndPerformDailyResetIfNeeded()

        // Auto Flip Clock Screensaver on idle
        if !isFlipClockActive && state.flipClockAutoIdleMinutes > 0 {
            let idleSeconds = CGEventSource.secondsSinceLastEventType(.combinedSessionState, eventType: CGEventType(rawValue: ~0)!)
            if idleSeconds >= Double(state.flipClockAutoIdleMinutes * 60) {
                enterFlipClock(fullscreen: true)
            }
        }

        guard isTimerRunning else { return }

        switch timerMode {
        case .stopwatch:
            elapsedStopwatchSeconds += 1
            if elapsedStopwatchSeconds % 60 == 0 {
                state.todayStudyMinutes += 1
                save()
            }

        case .pomodoro, .countdown:
            if remainingSeconds > 0 {
                remainingSeconds -= 1
                // Count completed focus minutes
                if (timerMode == .countdown || pomodoroPhase == .focus),
                   (totalPhaseSeconds - remainingSeconds) % 60 == 0,
                   remainingSeconds < totalPhaseSeconds {
                    state.todayStudyMinutes += 1
                    save()
                }
            }
            if remainingSeconds == 0 {
                handleTimerCompleted()
            }
        }
    }

    private func handleTimerCompleted() {
        isTimerRunning = false
        AmbientAudioEngine.shared.playCompletionChime()

        if timerMode == .pomodoro {
            if pomodoroPhase == .focus {
                state.pomodorosCompletedToday += 1
                save()
                pomodoroPhase = (state.pomodorosCompletedToday % 4 == 0) ? .longBreak : .shortBreak
            } else {
                pomodoroPhase = .focus
            }
            resetTimerForCurrentMode()
        } else {
            resetTimerForCurrentMode()
        }
    }

    func switchMode(_ mode: TimerMode) {
        isTimerRunning = false
        timerMode = mode
        resetTimerForCurrentMode()
    }

    func resetTimerForCurrentMode() {
        isTimerRunning = false
        switch timerMode {
        case .pomodoro:
            let mins: Int
            switch pomodoroPhase {
            case .focus: mins = state.focusMinutesSetting
            case .shortBreak: mins = state.shortBreakMinutesSetting
            case .longBreak: mins = state.longBreakMinutesSetting
            }
            remainingSeconds = mins * 60
            totalPhaseSeconds = max(1, mins * 60)
        case .countdown:
            remainingSeconds = countdownMinutes * 60
            totalPhaseSeconds = max(1, countdownMinutes * 60)
        case .stopwatch:
            elapsedStopwatchSeconds = 0
        }
    }

    func setCountdownPreset(minutes: Int) {
        isTimerRunning = false
        timerMode = .countdown
        countdownMinutes = minutes
        remainingSeconds = minutes * 60
        totalPhaseSeconds = minutes * 60
    }

    func skipPomodoroPhase() {
        isTimerRunning = false
        if pomodoroPhase == .focus {
            pomodoroPhase = .shortBreak
        } else {
            pomodoroPhase = .focus
        }
        resetTimerForCurrentMode()
    }

    var timerProgress: Double {
        switch timerMode {
        case .stopwatch:
            return Double(elapsedStopwatchSeconds % 60) / 60.0
        case .pomodoro, .countdown:
            guard totalPhaseSeconds > 0 else { return 0 }
            return 1.0 - (Double(remainingSeconds) / Double(totalPhaseSeconds))
        }
    }

    var formattedTimerString: String {
        let secs = timerMode == .stopwatch ? elapsedStopwatchSeconds : remainingSeconds
        let h = secs / 3600
        let m = (secs % 3600) / 60
        let s = secs % 60
        if h > 0 {
            return String(format: "%d:%02d:%02d", h, m, s)
        }
        return String(format: "%02d:%02d", m, s)
    }

    // MARK: - Background & Audio

    func selectTheme(_ theme: BackgroundTheme) {
        if theme == .customImage && state.customBackgroundPath == nil {
            chooseCustomBackground()
            return
        }
        state.selectedTheme = theme
        save()
    }

    func chooseCustomBackground() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            state.customBackgroundPath = url.path
            state.selectedTheme = .customImage
            save()
        }
    }

    func selectSound(_ sound: AmbientSound) {
        if sound == .customAudio && state.customAudioPath == nil {
            chooseCustomAudio()
            return
        }
        state.selectedSound = sound
        applyAudio()
        save()
    }

    func chooseCustomAudio() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.audio]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        if panel.runModal() == .OK, let url = panel.url {
            state.customAudioPath = url.path
            state.selectedSound = .customAudio
            applyAudio()
            save()
        }
    }

    func applyAudio() {
        AmbientAudioEngine.shared.configure(
            sound: state.selectedSound,
            volume: state.soundVolume,
            customAudioPath: state.customAudioPath
        )
    }

    func updateVolume(_ vol: Float) {
        state.soundVolume = vol
        AmbientAudioEngine.shared.setVolume(vol)
        save()
    }

    // MARK: - Flip Clock & Fullscreen Screensaver

    func enterFlipClock(fullscreen: Bool) {
        isFlipClockActive = true
        if fullscreen, let win = NSApplication.shared.windows.first(where: { $0.title == "FocusDay" }) {
            if !win.styleMask.contains(.fullScreen) {
                win.toggleFullScreen(nil)
            }
            win.makeKeyAndOrderFront(nil)
            NSApplication.shared.activate(ignoringOtherApps: true)
        }
    }

    func exitFlipClock() {
        isFlipClockActive = false
        if let win = NSApplication.shared.windows.first(where: { $0.title == "FocusDay" }) {
            if win.styleMask.contains(.fullScreen) {
                win.toggleFullScreen(nil)
            }
        }
    }
}
