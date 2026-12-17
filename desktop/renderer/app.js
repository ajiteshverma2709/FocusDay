const DEFAULT_TASKS = [
  { id: '1', scheduledTime: null, title: 'Deep focus session — 25 minutes', category: '1. Focus', durationMinutes: 25, isCompleted: false },
  { id: '2', scheduledTime: null, title: 'Daily movement or walk — 20 minutes', category: '2. Health', durationMinutes: 20, isCompleted: false },
  { id: '3', scheduledTime: null, title: 'Read or learn something new — 15 minutes', category: '3. Growth', durationMinutes: 15, isCompleted: false }
];

function todayKey() {
  const d = new Date();
  return `${d.getFullYear()}-${String(d.getMonth() + 1).padStart(2, '0')}-${String(d.getDate()).padStart(2, '0')}`;
}

let state = {
  dayNumber: 1,
  streakCount: 0,
  lastActiveDateKey: todayKey(),
  todayStudyMinutes: 0,
  pomodorosCompletedToday: 0,
  tasks: structuredClone(DEFAULT_TASKS),
  history: [],
  selectedTheme: 'misty-forest',
  customBackgroundPath: null,
  backgroundDimOpacity: 0.38,
  selectedSound: 'off',
  customAudioPath: null,
  soundVolume: 0.45,
  uiStyle: 'liquid-glass',
  useGlassIcons: true,
  dailyNotes: '',
  focusMinutesSetting: 25,
  shortBreakMinutesSetting: 5,
  longBreakMinutesSetting: 15,
  flipClock24Hour: false,
  flipClockShowSeconds: true,
  flipClockClassicDark: true
};

let timerMode = 'pomodoro';
let pomodoroPhase = 'focus';
let countdownMinutes = 30;
let remainingSeconds = 25 * 60;
let totalPhaseSeconds = 25 * 60;
let elapsedStopwatchSeconds = 0;
let isTimerRunning = false;
let activeTaskTitle = null;

// Web Audio API Ambient Synthesizer
let audioCtx = null;
let audioGain = null;
let audioNode = null;
let customAudioEl = null;

function stopSound() {
  if (audioNode) { try { audioNode.disconnect(); } catch {} audioNode = null; }
  if (customAudioEl) { customAudioEl.pause(); customAudioEl = null; }
}

function startSound(kind) {
  stopSound();
  if (kind === 'off') return;
  if (kind === 'custom-audio' && state.customAudioPath) {
    customAudioEl = new Audio(state.customAudioPath);
    customAudioEl.loop = true;
    customAudioEl.volume = state.soundVolume;
    customAudioEl.play().catch(() => {});
    return;
  }

  if (!audioCtx) audioCtx = new (window.AudioContext || window.webkitAudioContext)();
  if (audioCtx.state === 'suspended') audioCtx.resume();
  audioGain = audioCtx.createGain();
  audioGain.gain.value = state.soundVolume;
  audioGain.connect(audioCtx.destination);

  const bufSize = 4096;
  const proc = audioCtx.createScriptProcessor(bufSize, 1, 1);
  let brown = 0;
  let lp = 0;
  let dropEnv = 0;
  let sampleIdx = 0;
  const sr = audioCtx.sampleRate;

  proc.onaudioprocess = (e) => {
    const out = e.outputBuffer.getChannelData(0);
    for (let i = 0; i < bufSize; i++) {
      const t = sampleIdx / sr;
      const w = Math.random() * 2 - 1;
      let s = 0;
      if (kind === 'brown-noise') {
        brown = (brown + 0.02 * w) / 1.02;
        s = brown * 1.8;
      } else if (kind === 'soft-rain') {
        lp += 0.09 * (w - lp);
        if (sampleIdx % 2300 === 0 && w > 0.45) dropEnv = 0.25;
        dropEnv *= 0.996;
        s = lp * 0.42 + w * dropEnv * 0.35;
      } else if (kind === 'forest-breeze') {
        lp += 0.035 * (w - lp);
        s = lp * (0.45 + 0.35 * Math.sin(2 * Math.PI * 0.12 * t)) * 1.2;
      } else if (kind === 'lofi-pad') {
        const chords = [
          [261.63, 329.63, 392.0, 493.88],
          [220.0, 261.63, 329.63, 392.0],
          [174.61, 220.0, 261.63, 329.63],
          [196.0, 246.94, 293.66, 329.63]
        ];
        const freqs = chords[Math.floor(t / 4) % 4];
        const lt = t % 4;
        const env = Math.min(1, lt / 0.6) * Math.min(1, (4 - lt) / 0.6);
        let mix = 0;
        freqs.forEach((f, idx) => {
          mix += Math.sin(2 * Math.PI * f * (1 + (idx - 1.5) * 0.0015) * t) * 0.14;
          mix += Math.sin(2 * Math.PI * (f * 0.5) * t) * 0.06;
        });
        s = mix * env * 0.55 + w * 0.004;
      }
      out[i] = Math.max(-1, Math.min(1, s));
      sampleIdx++;
    }
  };
  proc.connect(audioGain);
  audioNode = proc;
}

function save() {
  window.focusAPI.saveState(state);
}

function checkDailyReset() {
  const today = todayKey();
  if (state.lastActiveDateKey && state.lastActiveDateKey !== today) {
    advanceDay(today);
  } else if (!state.lastActiveDateKey) {
    state.lastActiveDateKey = today;
    save();
  }
}

function advanceDay(dateKey) {
  const done = state.tasks.filter((t) => t.isCompleted).length;
  state.history.push({
    dateKey: state.lastActiveDateKey || dateKey,
    dayNumber: state.dayNumber,
    completedCount: done,
    totalCount: state.tasks.length,
    studyMinutes: state.todayStudyMinutes
  });
  state.history = state.history.slice(-30);
  state.streakCount = done > 0 ? state.streakCount + 1 : 0;
  state.dayNumber += 1;
  state.lastActiveDateKey = dateKey;
  state.todayStudyMinutes = 0;
  state.pomodorosCompletedToday = 0;
  state.tasks.forEach((t) => { t.isCompleted = false; });
  save();
  renderAll();
}

function stepBackOneDay() {
  if (state.dayNumber <= 1) return;
  state.dayNumber -= 1;
  state.history.pop();
  state.streakCount = Math.max(0, state.streakCount - 1);
  save();
  renderAll();
}

function resetToDayOne(clearHistory) {
  state.dayNumber = 1;
  state.streakCount = 0;
  state.todayStudyMinutes = 0;
  state.pomodorosCompletedToday = 0;
  state.lastActiveDateKey = todayKey();
  state.tasks.forEach((t) => { t.isCompleted = false; });
  if (clearHistory) state.history = [];
  resetTimer();
  save();
  renderAll();
}

function resetTimer() {
  isTimerRunning = false;
  if (timerMode === 'pomodoro') {
    const m = pomodoroPhase === 'focus'
      ? state.focusMinutesSetting
      : pomodoroPhase === 'shortBreak'
        ? state.shortBreakMinutesSetting
        : state.longBreakMinutesSetting;
    remainingSeconds = m * 60;
    totalPhaseSeconds = m * 60;
  } else if (timerMode === 'countdown') {
    remainingSeconds = countdownMinutes * 60;
    totalPhaseSeconds = countdownMinutes * 60;
  } else {
    elapsedStopwatchSeconds = 0;
  }
  renderTimer();
}

function formatSecs(secs) {
  const h = Math.floor(secs / 3600);
  const m = Math.floor((secs % 3600) / 60);
  const s = secs % 60;
  if (h > 0) return `${h}:${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
  return `${String(m).padStart(2, '0')}:${String(s).padStart(2, '0')}`;
}

function renderTimer() {
  const secs = timerMode === 'stopwatch' ? elapsedStopwatchSeconds : remainingSeconds;
  document.getElementById('timer-display').textContent = formatSecs(secs);
  document.getElementById('btn-timer-toggle').textContent = isTimerRunning ? 'Pause' : 'Start';
  document.getElementById('active-task-label').textContent = activeTaskTitle || `${state.pomodorosCompletedToday} pomodoros today`;

  const progress = timerMode === 'stopwatch'
    ? (elapsedStopwatchSeconds % 60) / 60
    : totalPhaseSeconds > 0 ? 1 - remainingSeconds / totalPhaseSeconds : 0;
  const circ = 2 * Math.PI * 52;
  document.getElementById('ring-progress').style.strokeDashoffset = String(circ * (1 - Math.max(0, Math.min(1, progress))));
}

function renderTheme() {
  document.body.className = `theme-${state.selectedTheme} ui-${state.uiStyle} ${state.useGlassIcons ? 'glass-icons' : ''}`;
  const bgLayer = document.getElementById('bg-layer');
  if (state.selectedTheme === 'custom-image' && state.customBackgroundPath) {
    bgLayer.style.backgroundImage = `url("${state.customBackgroundPath}")`;
  } else {
    bgLayer.style.backgroundImage = '';
  }
  document.getElementById('bg-dim').style.background = `rgba(0,0,0,${state.backgroundDimOpacity})`;
}

function renderTasks() {
  const list = document.getElementById('task-list');
  list.innerHTML = '';
  const cats = [...new Set(state.tasks.map((t) => t.category))];

  cats.forEach((cat) => {
    const h = document.createElement('div');
    h.className = 'cat-title';
    h.textContent = cat;
    list.appendChild(h);

    state.tasks.filter((t) => t.category === cat).forEach((task) => {
      const row = document.createElement('div');
      row.className = `task-row ${task.isCompleted ? 'done' : ''}`;

      const cb = document.createElement('input');
      cb.type = 'checkbox';
      cb.checked = task.isCompleted;
      cb.onchange = () => {
        task.isCompleted = cb.checked;
        save();
        renderAll();
      };
      row.appendChild(cb);

      if (task.scheduledTime) {
        const tm = document.createElement('span');
        tm.className = 'task-time';
        tm.textContent = task.scheduledTime;
        row.appendChild(tm);
      }

      const title = document.createElement('span');
      title.className = 'task-title';
      title.textContent = task.title;
      row.appendChild(title);

      if (task.durationMinutes) {
        const play = document.createElement('button');
        play.className = 'pill-sm';
        play.textContent = `▶ ${task.durationMinutes}m`;
        play.onclick = () => {
          activeTaskTitle = task.title;
          timerMode = 'countdown';
          countdownMinutes = task.durationMinutes;
          remainingSeconds = task.durationMinutes * 60;
          totalPhaseSeconds = task.durationMinutes * 60;
          isTimerRunning = true;
          renderTimer();
        };
        row.appendChild(play);
      }

      const del = document.createElement('button');
      del.className = 'link-btn';
      del.textContent = '✕';
      del.onclick = () => {
        state.tasks = state.tasks.filter((x) => x.id !== task.id);
        save();
        renderAll();
      };
      row.appendChild(del);

      list.appendChild(row);
    });
  });

  const done = state.tasks.filter((t) => t.isCompleted).length;
  const total = state.tasks.length;
  const pct = total ? Math.round((done / total) * 100) : 0;
  document.getElementById('progress-pct').textContent = `${pct}%`;
  document.getElementById('progress-fill').style.width = `${pct}%`;
  document.getElementById('stat-done').textContent = `${done}/${total} done`;
}

function renderAll() {
  document.getElementById('stat-day').textContent = `Day ${state.dayNumber}`;
  document.getElementById('btn-day-menu').textContent = `Day ${state.dayNumber} ▾`;
  document.getElementById('stat-streak').textContent = `${state.streakCount}d streak`;
  document.getElementById('stat-minutes').textContent = `${state.todayStudyMinutes}m today`;
  document.getElementById('daily-notes').value = state.dailyNotes || '';
  document.getElementById('toggle-glass-icons').checked = state.useGlassIcons;
  document.getElementById('dim-slider').value = state.backgroundDimOpacity;
  document.getElementById('vol-slider').value = state.soundVolume;
  renderTheme();
  renderTasks();
  renderTimer();
}

function updateFlipClock() {
  const now = new Date();
  const days = ['SUNDAY', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY'];
  const months = ['JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN', 'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC'];
  document.getElementById('flip-date').textContent = `${days[now.getDay()]}, ${months[now.getMonth()]} ${now.getDate()}`;

  let h = now.getHours();
  const ampm = h >= 12 ? 'PM' : 'AM';
  if (!state.flipClock24Hour) {
    h = h % 12 || 12;
  }
  document.getElementById('flip-hour').textContent = String(h).padStart(2, '0');
  document.getElementById('flip-min').textContent = String(now.getMinutes()).padStart(2, '0');
  document.getElementById('flip-sec').textContent = String(now.getSeconds()).padStart(2, '0');
  document.getElementById('flip-ampm').textContent = state.flipClock24Hour ? '' : ampm;
  document.getElementById('flip-sec-tile').classList.toggle('hidden', !state.flipClockShowSeconds);
  document.getElementById('flip-sec-colon').classList.toggle('hidden', !state.flipClockShowSeconds);
  document.getElementById('flip-view').classList.toggle('scenic', !state.flipClockClassicDark);
}

window.addEventListener('DOMContentLoaded', async () => {
  const saved = await window.focusAPI.loadState();
  if (saved) state = { ...state, ...saved };
  checkDailyReset();
  resetTimer();
  renderAll();
  startSound(state.selectedSound);

  // Day Menu
  const dayMenu = document.getElementById('day-menu');
  document.getElementById('btn-day-menu').onclick = () => dayMenu.classList.toggle('hidden');
  dayMenu.querySelectorAll('button').forEach((btn) => {
    btn.onclick = () => {
      dayMenu.classList.add('hidden');
      const act = btn.dataset.action;
      if (act === 'next-day') advanceDay(todayKey());
      if (act === 'prev-day') stepBackOneDay();
      if (act === 'reset-keep') resetToDayOne(false);
      if (act === 'reset-all') resetToDayOne(true);
    };
  });

  // Add Task
  document.getElementById('add-task-form').onsubmit = (e) => {
    e.preventDefault();
    const title = document.getElementById('new-title').value.trim();
    if (!title) return;
    const time = document.getElementById('new-time').value.trim() || null;
    const cat = document.getElementById('new-category').value.trim() || '1. Focus';
    const mins = parseInt(document.getElementById('new-mins').value, 10) || null;
    state.tasks.push({ id: String(Date.now()), scheduledTime: time, title, category: cat, durationMinutes: mins, isCompleted: false });
    document.getElementById('new-title').value = '';
    document.getElementById('new-time').value = '';
    document.getElementById('new-mins').value = '';
    save();
    renderAll();
  };

  // Notes
  document.getElementById('daily-notes').oninput = (e) => {
    state.dailyNotes = e.target.value;
    save();
  };

  // Timer controls
  document.querySelectorAll('#timer-modes button').forEach((b) => {
    b.onclick = () => {
      document.querySelectorAll('#timer-modes button').forEach((x) => x.classList.remove('active'));
      b.classList.add('active');
      timerMode = b.dataset.mode;
      document.getElementById('pomo-controls').classList.toggle('hidden', timerMode !== 'pomodoro');
      document.getElementById('countdown-presets').classList.toggle('hidden', timerMode !== 'countdown');
      resetTimer();
    };
  });

  document.querySelectorAll('#pomo-controls [data-phase]').forEach((b) => {
    b.onclick = () => {
      document.querySelectorAll('#pomo-controls [data-phase]').forEach((x) => x.classList.remove('active'));
      b.classList.add('active');
      pomodoroPhase = b.dataset.phase;
      resetTimer();
    };
  });

  document.querySelectorAll('#pomo-controls [data-preset]').forEach((b) => {
    b.onclick = () => {
      document.querySelectorAll('#pomo-controls [data-preset]').forEach((x) => x.classList.remove('active'));
      b.classList.add('active');
      const [f, s, l] = b.dataset.preset.split(',').map(Number);
      state.focusMinutesSetting = f;
      state.shortBreakMinutesSetting = s;
      state.longBreakMinutesSetting = l;
      save();
      resetTimer();
    };
  });

  document.querySelectorAll('#countdown-presets [data-mins]').forEach((b) => {
    b.onclick = () => {
      document.querySelectorAll('#countdown-presets [data-mins]').forEach((x) => x.classList.remove('active'));
      b.classList.add('active');
      countdownMinutes = Number(b.dataset.mins);
      resetTimer();
    };
  });

  document.getElementById('btn-timer-toggle').onclick = () => { isTimerRunning = !isTimerRunning; renderTimer(); };
  document.getElementById('btn-timer-reset').onclick = resetTimer;

  // UI Style & Ambience
  document.getElementById('toggle-glass-icons').onchange = (e) => { state.useGlassIcons = e.target.checked; save(); renderTheme(); };
  document.querySelectorAll('#ui-style-picker button').forEach((b) => {
    b.onclick = () => {
      document.querySelectorAll('#ui-style-picker button').forEach((x) => x.classList.remove('active'));
      b.classList.add('active');
      state.uiStyle = b.dataset.uistyle;
      save();
      renderTheme();
    };
  });

  document.querySelectorAll('#bg-picker button').forEach((b) => {
    b.onclick = async () => {
      if (b.dataset.bg === 'custom-image' && !state.customBackgroundPath) {
        const p = await window.focusAPI.pickFile('image');
        if (!p) return;
        state.customBackgroundPath = p;
      }
      document.querySelectorAll('#bg-picker button').forEach((x) => x.classList.remove('active'));
      b.classList.add('active');
      state.selectedTheme = b.dataset.bg;
      save();
      renderTheme();
    };
  });

  document.getElementById('btn-pick-bg').onclick = async () => {
    const p = await window.focusAPI.pickFile('image');
    if (p) { state.customBackgroundPath = p; state.selectedTheme = 'custom-image'; save(); renderTheme(); }
  };

  document.getElementById('dim-slider').oninput = (e) => { state.backgroundDimOpacity = Number(e.target.value); save(); renderTheme(); };

  document.querySelectorAll('#sound-picker button').forEach((b) => {
    b.onclick = async () => {
      if (b.dataset.sound === 'custom-audio' && !state.customAudioPath) {
        const p = await window.focusAPI.pickFile('audio');
        if (!p) return;
        state.customAudioPath = p;
      }
      document.querySelectorAll('#sound-picker button').forEach((x) => x.classList.remove('active'));
      b.classList.add('active');
      state.selectedSound = b.dataset.sound;
      save();
      startSound(state.selectedSound);
    };
  });

  document.getElementById('btn-pick-audio').onclick = async () => {
    const p = await window.focusAPI.pickFile('audio');
    if (p) { state.customAudioPath = p; state.selectedSound = 'custom-audio'; save(); startSound('custom-audio'); }
  };

  document.getElementById('vol-slider').oninput = (e) => {
    state.soundVolume = Number(e.target.value);
    if (audioGain) audioGain.gain.value = state.soundVolume;
    if (customAudioEl) customAudioEl.volume = state.soundVolume;
    save();
  };

  // Flip Clock
  const enterFlip = () => {
    document.getElementById('main-view').classList.add('hidden');
    document.getElementById('flip-view').classList.remove('hidden');
    window.focusAPI.setFullscreen(true);
    updateFlipClock();
  };
  const exitFlip = () => {
    document.getElementById('flip-view').classList.add('hidden');
    document.getElementById('main-view').classList.remove('hidden');
    window.focusAPI.setFullscreen(false);
  };
  document.getElementById('btn-flip-clock').onclick = enterFlip;
  document.getElementById('btn-exit-flip').onclick = exitFlip;
  window.addEventListener('keydown', (e) => { if (e.key === 'Escape') exitFlip(); });

  document.getElementById('flip-24h').onchange = (e) => { state.flipClock24Hour = e.target.checked; save(); updateFlipClock(); };
  document.getElementById('flip-sec-toggle').onchange = (e) => { state.flipClockShowSeconds = e.target.checked; save(); updateFlipClock(); };
  document.getElementById('flip-matte-toggle').onchange = (e) => { state.flipClockClassicDark = e.target.checked; save(); updateFlipClock(); };

  setInterval(() => {
    checkDailyReset();
    updateFlipClock();
    if (!isTimerRunning) return;

    if (timerMode === 'stopwatch') {
      elapsedStopwatchSeconds += 1;
      if (elapsedStopwatchSeconds % 60 === 0) { state.todayStudyMinutes += 1; save(); renderAll(); }
    } else if (remainingSeconds > 0) {
      remainingSeconds -= 1;
      if ((timerMode === 'countdown' || pomodoroPhase === 'focus') && (totalPhaseSeconds - remainingSeconds) % 60 === 0 && remainingSeconds < totalPhaseSeconds) {
        state.todayStudyMinutes += 1;
        save();
        document.getElementById('stat-minutes').textContent = `${state.todayStudyMinutes}m today`;
      }
      if (remainingSeconds === 0) {
        isTimerRunning = false;
        if (timerMode === 'pomodoro') {
          if (pomodoroPhase === 'focus') {
            state.pomodorosCompletedToday += 1;
            pomodoroPhase = state.pomodorosCompletedToday % 4 === 0 ? 'longBreak' : 'shortBreak';
          } else {
            pomodoroPhase = 'focus';
          }
        }
        save();
        resetTimer();
      }
    }
    renderTimer();
  }, 1000);
});
