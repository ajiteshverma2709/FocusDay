package com.local.focusday

import android.app.Application
import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class FocusViewModel(application: Application) : AndroidViewModel(application) {
    private val prefs = application.getSharedPreferences("focusday_prefs", Context.MODE_PRIVATE)
    private val audioEngine = AmbientAudioEngine(application.applicationContext)

    var state by mutableStateOf(loadState())
        private set

    var activeTaskTitle by mutableStateOf<String?>(null)
    var timerMode by mutableStateOf(TimerMode.POMODORO)
    var pomodoroPhase by mutableStateOf(PomodoroPhase.FOCUS)
    var countdownMinutes by mutableIntStateOf(30)
    var remainingSeconds by mutableIntStateOf(25 * 60)
    var totalPhaseSeconds by mutableIntStateOf(25 * 60)
    var elapsedStopwatchSeconds by mutableIntStateOf(0)
    var isTimerRunning by mutableStateOf(false)
    var isFlipClockActive by mutableStateOf(false)
    var currentTimeMillis by mutableLongStateOf(System.currentTimeMillis())

    init {
        checkDailyReset()
        resetTimerForCurrentMode()
        audioEngine.configure(state.selectedSound, state.soundVolume, state.customAudioUri)

        viewModelScope.launch {
            while (true) {
                delay(1000L)
                currentTimeMillis = System.currentTimeMillis()
                onTick()
            }
        }
    }

    override fun onCleared() {
        super.onCleared()
        audioEngine.stopAll()
    }

    private fun todayKey(): String =
        SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

    private fun loadState(): FocusState {
        val raw = prefs.getString("state_json", null)
        return if (raw != null) {
            runCatching { FocusState.fromJson(raw) }.getOrDefault(FocusState(lastActiveDateKey = todayKey()))
        } else {
            FocusState(lastActiveDateKey = todayKey())
        }
    }

    private fun save() {
        prefs.edit().putString("state_json", state.toJson()).apply()
    }

    fun checkDailyReset() {
        val today = todayKey()
        if (state.lastActiveDateKey.isBlank()) {
            state = state.copy(lastActiveDateKey = today)
            save()
            return
        }
        if (state.lastActiveDateKey != today) {
            advanceToNewDay(today)
        }
    }

    fun startNewDayManually() {
        advanceToNewDay(todayKey())
    }

    fun stepBackOneDay() {
        if (state.dayNumber <= 1) return
        state = state.copy(
            dayNumber = state.dayNumber - 1,
            streakCount = maxOf(0, state.streakCount - 1),
            history = if (state.history.isNotEmpty()) state.history.dropLast(1) else state.history
        )
        save()
    }

    fun resetToDayOne(clearHistory: Boolean) {
        state = state.copy(
            dayNumber = 1,
            streakCount = 0,
            todayStudyMinutes = 0,
            pomodorosCompletedToday = 0,
            lastActiveDateKey = todayKey(),
            tasks = state.tasks.map { it.copy(isCompleted = false) },
            history = if (clearHistory) emptyList() else state.history
        )
        resetTimerForCurrentMode()
        save()
    }

    fun setPomodoroPreset(focus: Int, shortBreak: Int, longBreak: Int) {
        state = state.copy(
            focusMinutesSetting = focus,
            shortBreakMinutesSetting = shortBreak,
            longBreakMinutesSetting = longBreak
        )
        save()
        if (timerMode == TimerMode.POMODORO) {
            resetTimerForCurrentMode()
        }
    }

    fun updateNotes(text: String) {
        state = state.copy(dailyNotes = text)
        save()
    }

    fun selectUIStyle(style: UIStyle) {
        state = state.copy(uiStyle = style)
        save()
    }

    fun toggleGlassIcons(enabled: Boolean) {
        state = state.copy(useGlassIcons = enabled)
        save()
    }

    private fun advanceToNewDay(dateKey: String) {
        val completed = state.tasks.count { it.isCompleted }
        val total = state.tasks.size
        val rec = DayRecord(
            dateKey = state.lastActiveDateKey.ifBlank { dateKey },
            dayNumber = state.dayNumber,
            completedCount = completed,
            totalCount = total,
            studyMinutes = state.todayStudyMinutes
        )
        val newHistory = (state.history + rec).takeLast(30)
        val newStreak = if (completed > 0) state.streakCount + 1 else 0
        state = state.copy(
            dayNumber = state.dayNumber + 1,
            streakCount = newStreak,
            lastActiveDateKey = dateKey,
            todayStudyMinutes = 0,
            pomodorosCompletedToday = 0,
            tasks = state.tasks.map { it.copy(isCompleted = false) },
            history = newHistory
        )
        save()
    }

    fun toggleTask(id: String) {
        state = state.copy(
            tasks = state.tasks.map { if (it.id == id) it.copy(isCompleted = !it.isCompleted) else it }
        )
        save()
    }

    fun addTask(time: String, title: String, category: String, minutes: Int?) {
        val trimmed = title.trim()
        if (trimmed.isEmpty()) return
        val newTask = RoutineTask(
            scheduledTime = time.trim().ifEmpty { null },
            title = trimmed,
            category = category.trim().ifEmpty { "1. Focus" },
            durationMinutes = minutes?.takeIf { it > 0 }
        )
        state = state.copy(tasks = state.tasks + newTask)
        save()
    }

    fun deleteTask(id: String) {
        state = state.copy(tasks = state.tasks.filterNot { it.id == id })
        save()
    }

    fun startTimerForTask(task: RoutineTask) {
        activeTaskTitle = task.title
        if (task.durationMinutes != null && task.durationMinutes > 0) {
            timerMode = TimerMode.COUNTDOWN
            countdownMinutes = task.durationMinutes
            remainingSeconds = task.durationMinutes * 60
            totalPhaseSeconds = task.durationMinutes * 60
        } else {
            timerMode = TimerMode.POMODORO
            pomodoroPhase = PomodoroPhase.FOCUS
            remainingSeconds = state.focusMinutesSetting * 60
            totalPhaseSeconds = state.focusMinutesSetting * 60
        }
        isTimerRunning = true
    }

    private fun onTick() {
        checkDailyReset()
        if (!isTimerRunning) return

        when (timerMode) {
            TimerMode.STOPWATCH -> {
                elapsedStopwatchSeconds += 1
                if (elapsedStopwatchSeconds % 60 == 0) {
                    state = state.copy(todayStudyMinutes = state.todayStudyMinutes + 1)
                    save()
                }
            }
            TimerMode.POMODORO, TimerMode.COUNTDOWN -> {
                if (remainingSeconds > 0) {
                    remainingSeconds -= 1
                    if ((timerMode == TimerMode.COUNTDOWN || pomodoroPhase == PomodoroPhase.FOCUS) &&
                        (totalPhaseSeconds - remainingSeconds) % 60 == 0 &&
                        remainingSeconds < totalPhaseSeconds
                    ) {
                        state = state.copy(todayStudyMinutes = state.todayStudyMinutes + 1)
                        save()
                    }
                }
                if (remainingSeconds == 0) {
                    isTimerRunning = false
                    audioEngine.playCompletionChime()
                    if (timerMode == TimerMode.POMODORO) {
                        if (pomodoroPhase == PomodoroPhase.FOCUS) {
                            val nextPomo = state.pomodorosCompletedToday + 1
                            state = state.copy(pomodorosCompletedToday = nextPomo)
                            save()
                            pomodoroPhase = if (nextPomo % 4 == 0) PomodoroPhase.LONG_BREAK else PomodoroPhase.SHORT_BREAK
                        } else {
                            pomodoroPhase = PomodoroPhase.FOCUS
                        }
                    }
                    resetTimerForCurrentMode()
                }
            }
        }
    }

    fun switchMode(mode: TimerMode) {
        isTimerRunning = false
        timerMode = mode
        resetTimerForCurrentMode()
    }

    fun resetTimerForCurrentMode() {
        isTimerRunning = false
        when (timerMode) {
            TimerMode.POMODORO -> {
                val mins = when (pomodoroPhase) {
                    PomodoroPhase.FOCUS -> state.focusMinutesSetting
                    PomodoroPhase.SHORT_BREAK -> state.shortBreakMinutesSetting
                    PomodoroPhase.LONG_BREAK -> state.longBreakMinutesSetting
                }
                remainingSeconds = mins * 60
                totalPhaseSeconds = mins * 60
            }
            TimerMode.COUNTDOWN -> {
                remainingSeconds = countdownMinutes * 60
                totalPhaseSeconds = countdownMinutes * 60
            }
            TimerMode.STOPWATCH -> {
                elapsedStopwatchSeconds = 0
            }
        }
    }

    fun setCountdownPreset(minutes: Int) {
        isTimerRunning = false
        timerMode = TimerMode.COUNTDOWN
        countdownMinutes = minutes
        remainingSeconds = minutes * 60
        totalPhaseSeconds = minutes * 60
    }

    fun formattedTimerString(): String {
        val secs = if (timerMode == TimerMode.STOPWATCH) elapsedStopwatchSeconds else remainingSeconds
        val h = secs / 3600
        val m = (secs % 3600) / 60
        val s = secs % 60
        return if (h > 0) String.format(Locale.US, "%d:%02d:%02d", h, m, s)
        else String.format(Locale.US, "%02d:%02d", m, s)
    }

    fun timerProgress(): Float {
        return when (timerMode) {
            TimerMode.STOPWATCH -> (elapsedStopwatchSeconds % 60) / 60f
            TimerMode.POMODORO, TimerMode.COUNTDOWN -> {
                if (totalPhaseSeconds <= 0) 0f
                else 1f - (remainingSeconds.toFloat() / totalPhaseSeconds.toFloat())
            }
        }
    }

    fun selectTheme(theme: BackgroundTheme) {
        state = state.copy(selectedTheme = theme)
        save()
    }

    fun setCustomBackgroundUri(uri: String) {
        state = state.copy(selectedTheme = BackgroundTheme.CUSTOM_IMAGE, customBackgroundUri = uri)
        save()
    }

    fun setDimOpacity(dim: Float) {
        state = state.copy(backgroundDimOpacity = dim)
        save()
    }

    fun selectSound(sound: AmbientSound) {
        state = state.copy(selectedSound = sound)
        audioEngine.configure(sound, state.soundVolume, state.customAudioUri)
        save()
    }

    fun setCustomAudioUri(uri: String) {
        state = state.copy(selectedSound = AmbientSound.CUSTOM_AUDIO, customAudioUri = uri)
        audioEngine.configure(AmbientSound.CUSTOM_AUDIO, state.soundVolume, uri)
        save()
    }

    fun updateVolume(vol: Float) {
        state = state.copy(soundVolume = vol)
        audioEngine.setVolume(vol)
        save()
    }

    fun toggleFlip24h(v: Boolean) {
        state = state.copy(flipClock24Hour = v)
        save()
    }

    fun toggleFlipSeconds(v: Boolean) {
        state = state.copy(flipClockShowSeconds = v)
        save()
    }

    fun toggleFlipClassic(v: Boolean) {
        state = state.copy(flipClockClassicDark = v)
        save()
    }
}
