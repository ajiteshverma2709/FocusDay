import Foundation

struct RoutineTask: Identifiable, Codable, Hashable {
    var id: UUID = UUID()
    var scheduledTime: String? // e.g., "12:30 PM"
    var title: String
    var category: String
    var durationMinutes: Int? // e.g., 30, 10, 20 for quick-starting the timer
    var isCompleted: Bool = false
}

struct DayRecord: Identifiable, Codable, Hashable {
    var id: String { dateKey }
    let dateKey: String // "yyyy-MM-dd"
    let dayNumber: Int
    let completedCount: Int
    let totalCount: Int
    let studyMinutes: Int
}

enum TimerMode: String, CaseIterable, Identifiable {
    case pomodoro = "Pomodoro"
    case countdown = "Timer"
    case stopwatch = "Stopwatch"

    var id: String { rawValue }
}

enum PomodoroPhase: String {
    case focus = "Focus"
    case shortBreak = "Short Break"
    case longBreak = "Long Break"
}

enum BackgroundTheme: String, CaseIterable, Identifiable, Codable {
    case mistyForest = "Misty Forest"
    case cozySunset = "Warm Sunset"
    case starryNight = "Starry Night"
    case rainyWindow = "Rainy Evening"
    case zenMinimal = "Zen Slate"
    case customImage = "Custom Image"

    var id: String { rawValue }
}

enum AmbientSound: String, CaseIterable, Identifiable, Codable {
    case off = "Off"
    case lofiPad = "Lo-Fi Pad"
    case softRain = "Soft Rain"
    case brownNoise = "Warm Noise"
    case forestBreeze = "Forest Breeze"
    case customAudio = "Custom Audio"

    var id: String { rawValue }
}

enum UIStyle: String, CaseIterable, Identifiable, Codable {
    case liquidGlass = "Liquid Glass"
    case softAurora = "Soft Aurora"
    case minimalDark = "Minimal Matte"

    var id: String { rawValue }
}

struct PersistedState: Codable {
    var goalTitle: String = "Daily Routine"
    var dayNumber: Int = 1
    var streakCount: Int = 0
    var lastActiveDateKey: String = ""
    var todayStudyMinutes: Int = 0
    var pomodorosCompletedToday: Int = 0
    var tasks: [RoutineTask] = PersistedState.defaultStarterTasks()
    var history: [DayRecord] = []
    var selectedTheme: BackgroundTheme = .mistyForest
    var customBackgroundPath: String?
    var backgroundDimOpacity: Double = 0.38
    var selectedSound: AmbientSound = .off
    var customAudioPath: String?
    var soundVolume: Float = 0.45

    // UI & Notes
    var uiStyle: UIStyle = .liquidGlass
    var useGlassIcons: Bool = true
    var dailyNotes: String = ""
    var focusMinutesSetting: Int = 25
    var shortBreakMinutesSetting: Int = 5
    var longBreakMinutesSetting: Int = 15

    // Flip Clock & Screensaver
    var flipClock24Hour: Bool = false
    var flipClockShowSeconds: Bool = true
    var flipClockClassicDark: Bool = true
    var flipClockAutoIdleMinutes: Int = 0 // 0 = Off, 1, 3, 5, 10

    static func defaultStarterTasks() -> [RoutineTask] {
        [
            RoutineTask(scheduledTime: nil, title: "Deep focus session — 25 minutes", category: "1. Focus", durationMinutes: 25),
            RoutineTask(scheduledTime: nil, title: "Daily movement or walk — 20 minutes", category: "2. Health", durationMinutes: 20),
            RoutineTask(scheduledTime: nil, title: "Read or learn something new — 15 minutes", category: "3. Growth", durationMinutes: 15)
        ]
    }
}
