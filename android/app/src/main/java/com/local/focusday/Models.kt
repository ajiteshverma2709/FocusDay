package com.local.focusday

import org.json.JSONArray
import org.json.JSONObject
import java.util.UUID

data class RoutineTask(
    val id: String = UUID.randomUUID().toString(),
    val scheduledTime: String? = null,
    val title: String,
    val category: String,
    val durationMinutes: Int? = null,
    val isCompleted: Boolean = false
)

data class DayRecord(
    val dateKey: String,
    val dayNumber: Int,
    val completedCount: Int,
    val totalCount: Int,
    val studyMinutes: Int
)

enum class TimerMode(val label: String) {
    POMODORO("Pomodoro"),
    COUNTDOWN("Timer"),
    STOPWATCH("Stopwatch")
}

enum class PomodoroPhase(val label: String) {
    FOCUS("Focus"),
    SHORT_BREAK("Short Break"),
    LONG_BREAK("Long Break")
}

enum class BackgroundTheme(val label: String) {
    MISTY_FOREST("Misty Forest"),
    COZY_SUNSET("Warm Sunset"),
    STARRY_NIGHT("Starry Night"),
    RAINY_WINDOW("Rainy Evening"),
    ZEN_SLATE("Zen Slate"),
    CUSTOM_IMAGE("Custom Image")
}

enum class AmbientSound(val label: String) {
    OFF("Off"),
    LOFI_PAD("Lo-Fi Pad"),
    SOFT_RAIN("Soft Rain"),
    BROWN_NOISE("Warm Noise"),
    FOREST_BREEZE("Forest Breeze"),
    CUSTOM_AUDIO("Custom Audio")
}

enum class UIStyle(val label: String) {
    LIQUID_GLASS("Liquid Glass"),
    SOFT_AURORA("Soft Aurora"),
    MINIMAL_DARK("Minimal Matte")
}

data class FocusState(
    val dayNumber: Int = 1,
    val streakCount: Int = 0,
    val lastActiveDateKey: String = "",
    val todayStudyMinutes: Int = 0,
    val pomodorosCompletedToday: Int = 0,
    val tasks: List<RoutineTask> = defaultStarterTasks(),
    val history: List<DayRecord> = emptyList(),
    val selectedTheme: BackgroundTheme = BackgroundTheme.MISTY_FOREST,
    val customBackgroundUri: String? = null,
    val backgroundDimOpacity: Float = 0.38f,
    val selectedSound: AmbientSound = AmbientSound.OFF,
    val customAudioUri: String? = null,
    val soundVolume: Float = 0.45f,
    val uiStyle: UIStyle = UIStyle.LIQUID_GLASS,
    val useGlassIcons: Boolean = true,
    val dailyNotes: String = "",
    val focusMinutesSetting: Int = 25,
    val shortBreakMinutesSetting: Int = 5,
    val longBreakMinutesSetting: Int = 15,
    val flipClock24Hour: Boolean = false,
    val flipClockShowSeconds: Boolean = true,
    val flipClockClassicDark: Boolean = true
) {
    fun toJson(): String {
        val root = JSONObject()
        root.put("dayNumber", dayNumber)
        root.put("streakCount", streakCount)
        root.put("lastActiveDateKey", lastActiveDateKey)
        root.put("todayStudyMinutes", todayStudyMinutes)
        root.put("pomodorosCompletedToday", pomodorosCompletedToday)
        root.put("selectedTheme", selectedTheme.name)
        root.put("customBackgroundUri", customBackgroundUri ?: JSONObject.NULL)
        root.put("backgroundDimOpacity", backgroundDimOpacity.toDouble())
        root.put("selectedSound", selectedSound.name)
        root.put("customAudioUri", customAudioUri ?: JSONObject.NULL)
        root.put("soundVolume", soundVolume.toDouble())
        root.put("uiStyle", uiStyle.name)
        root.put("useGlassIcons", useGlassIcons)
        root.put("dailyNotes", dailyNotes)
        root.put("focusMinutesSetting", focusMinutesSetting)
        root.put("shortBreakMinutesSetting", shortBreakMinutesSetting)
        root.put("longBreakMinutesSetting", longBreakMinutesSetting)
        root.put("flipClock24Hour", flipClock24Hour)
        root.put("flipClockShowSeconds", flipClockShowSeconds)
        root.put("flipClockClassicDark", flipClockClassicDark)

        val tasksArr = JSONArray()
        for (t in tasks) {
            val obj = JSONObject()
            obj.put("id", t.id)
            obj.put("scheduledTime", t.scheduledTime ?: JSONObject.NULL)
            obj.put("title", t.title)
            obj.put("category", t.category)
            obj.put("durationMinutes", t.durationMinutes ?: JSONObject.NULL)
            obj.put("isCompleted", t.isCompleted)
            tasksArr.put(obj)
        }
        root.put("tasks", tasksArr)

        val histArr = JSONArray()
        for (h in history) {
            val obj = JSONObject()
            obj.put("dateKey", h.dateKey)
            obj.put("dayNumber", h.dayNumber)
            obj.put("completedCount", h.completedCount)
            obj.put("totalCount", h.totalCount)
            obj.put("studyMinutes", h.studyMinutes)
            histArr.put(obj)
        }
        root.put("history", histArr)
        return root.toString()
    }

    companion object {
        fun fromJson(raw: String): FocusState {
            val root = JSONObject(raw)
            val tasks = mutableListOf<RoutineTask>()
            val tasksArr = root.optJSONArray("tasks")
            if (tasksArr != null) {
                for (i in 0 until tasksArr.length()) {
                    val o = tasksArr.getJSONObject(i)
                    tasks.add(
                        RoutineTask(
                            id = o.optString("id", UUID.randomUUID().toString()),
                            scheduledTime = if (o.isNull("scheduledTime")) null else o.optString("scheduledTime"),
                            title = o.optString("title", ""),
                            category = o.optString("category", "Routine"),
                            durationMinutes = if (o.isNull("durationMinutes")) null else o.optInt("durationMinutes"),
                            isCompleted = o.optBoolean("isCompleted", false)
                        )
                    )
                }
            }

            val history = mutableListOf<DayRecord>()
            val histArr = root.optJSONArray("history")
            if (histArr != null) {
                for (i in 0 until histArr.length()) {
                    val o = histArr.getJSONObject(i)
                    history.add(
                        DayRecord(
                            dateKey = o.optString("dateKey", ""),
                            dayNumber = o.optInt("dayNumber", 1),
                            completedCount = o.optInt("completedCount", 0),
                            totalCount = o.optInt("totalCount", 0),
                            studyMinutes = o.optInt("studyMinutes", 0)
                        )
                    )
                }
            }

            return FocusState(
                dayNumber = root.optInt("dayNumber", 1),
                streakCount = root.optInt("streakCount", 0),
                lastActiveDateKey = root.optString("lastActiveDateKey", ""),
                todayStudyMinutes = root.optInt("todayStudyMinutes", 0),
                pomodorosCompletedToday = root.optInt("pomodorosCompletedToday", 0),
                tasks = if (tasks.isEmpty()) defaultStarterTasks() else tasks,
                history = history,
                selectedTheme = runCatching {
                    BackgroundTheme.valueOf(root.optString("selectedTheme", "MISTY_FOREST"))
                }.getOrDefault(BackgroundTheme.MISTY_FOREST),
                customBackgroundUri = if (root.isNull("customBackgroundUri")) null else root.optString("customBackgroundUri"),
                backgroundDimOpacity = root.optDouble("backgroundDimOpacity", 0.38).toFloat(),
                selectedSound = runCatching {
                    AmbientSound.valueOf(root.optString("selectedSound", "OFF"))
                }.getOrDefault(AmbientSound.OFF),
                customAudioUri = if (root.isNull("customAudioUri")) null else root.optString("customAudioUri"),
                soundVolume = root.optDouble("soundVolume", 0.45).toFloat(),
                uiStyle = runCatching {
                    UIStyle.valueOf(root.optString("uiStyle", "LIQUID_GLASS"))
                }.getOrDefault(UIStyle.LIQUID_GLASS),
                useGlassIcons = root.optBoolean("useGlassIcons", true),
                dailyNotes = root.optString("dailyNotes", ""),
                focusMinutesSetting = root.optInt("focusMinutesSetting", 25),
                shortBreakMinutesSetting = root.optInt("shortBreakMinutesSetting", 5),
                longBreakMinutesSetting = root.optInt("longBreakMinutesSetting", 15),
                flipClock24Hour = root.optBoolean("flipClock24Hour", false),
                flipClockShowSeconds = root.optBoolean("flipClockShowSeconds", true),
                flipClockClassicDark = root.optBoolean("flipClockClassicDark", true)
            )
        }

        fun defaultStarterTasks(): List<RoutineTask> = listOf(
            RoutineTask(title = "Deep focus session — 25 minutes", category = "1. Focus", durationMinutes = 25),
            RoutineTask(title = "Daily movement or walk — 20 minutes", category = "2. Health", durationMinutes = 20),
            RoutineTask(title = "Read or learn something new — 15 minutes", category = "3. Growth", durationMinutes = 15)
        )
    }
}
