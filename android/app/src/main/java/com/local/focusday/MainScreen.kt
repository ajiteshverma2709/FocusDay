package com.local.focusday

import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.CheckBox
import androidx.compose.material.icons.filled.CheckBoxOutlineBlank
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material.icons.filled.Refresh
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.WbSunny
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextDecoration
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Composable
fun MainScreen(vm: FocusViewModel) {
    if (vm.isFlipClockActive) {
        FlipClockScreen(vm = vm)
        return
    }

    var selectedTab by remember { mutableIntStateOf(0) }
    var showDayMenu by remember { mutableStateOf(false) }
    val state = vm.state
    val completed = state.tasks.count { it.isCompleted }
    val total = state.tasks.size

    Box(modifier = Modifier.fillMaxSize()) {
        PeacefulBackground(
            theme = state.selectedTheme,
            customUri = state.customBackgroundUri,
            dimOpacity = state.backgroundDimOpacity
        )

        Column(
            modifier = Modifier
                .fillMaxSize()
                .statusBarsPadding()
        ) {
            // Top App Bar
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp, vertical = 10.dp),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.SpaceBetween
            ) {
                Text(
                    text = "FocusDay",
                    color = Color.White,
                    fontSize = 22.sp,
                    fontWeight = FontWeight.Bold
                )

                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                    StatChip("D${state.dayNumber}")
                    StatChip("${state.streakCount}d")
                    StatChip("$completed/$total")

                    GlassIconButton(
                        icon = Icons.Default.Schedule,
                        tint = Color(0xFF22D3EE),
                        useGlass = state.useGlassIcons,
                        onClick = { vm.isFlipClockActive = true }
                    )

                    Box {
                        GlassIconButton(
                            icon = Icons.Default.WbSunny,
                            tint = Color(0xFFFACC15),
                            useGlass = state.useGlassIcons,
                            onClick = { showDayMenu = true }
                        )
                        DropdownMenu(expanded = showDayMenu, onDismissRequest = { showDayMenu = false }) {
                            DropdownMenuItem(
                                text = { Text("Advance to Day ${state.dayNumber + 1}") },
                                onClick = {
                                    vm.startNewDayManually()
                                    showDayMenu = false
                                }
                            )
                            DropdownMenuItem(
                                text = { Text("Step Back to Day ${maxOf(1, state.dayNumber - 1)}") },
                                enabled = state.dayNumber > 1,
                                onClick = {
                                    vm.stepBackOneDay()
                                    showDayMenu = false
                                }
                            )
                            DropdownMenuItem(
                                text = { Text("Reset to Day 1 (Keep History)") },
                                onClick = {
                                    vm.resetToDayOne(clearHistory = false)
                                    showDayMenu = false
                                }
                            )
                            DropdownMenuItem(
                                text = { Text("Full Reset to Day 1 (Clear All)") },
                                onClick = {
                                    vm.resetToDayOne(clearHistory = true)
                                    showDayMenu = false
                                }
                            )
                        }
                    }
                }
            }

            // Tab Content
            Box(
                modifier = Modifier
                    .weight(1f)
                    .fillMaxWidth()
                    .padding(horizontal = 16.dp)
            ) {
                when (selectedTab) {
                    0 -> RoutineTab(vm)
                    1 -> TimerTab(vm)
                    else -> AmbienceTab(vm)
                }
            }

            // Bottom Navigation
            NavigationBar(containerColor = Color.Black.copy(alpha = 0.45f)) {
                NavigationBarItem(
                    selected = selectedTab == 0,
                    onClick = { selectedTab = 0 },
                    icon = { Icon(Icons.Default.CheckBox, contentDescription = null) },
                    label = { Text("Routine") }
                )
                NavigationBarItem(
                    selected = selectedTab == 1,
                    onClick = { selectedTab = 1 },
                    icon = { Icon(Icons.Default.Schedule, contentDescription = null) },
                    label = { Text("Timer") }
                )
                NavigationBarItem(
                    selected = selectedTab == 2,
                    onClick = { selectedTab = 2 },
                    icon = { Icon(Icons.Default.PlayArrow, contentDescription = null) },
                    label = { Text("Ambience") }
                )
            }
        }
    }
}

@Composable
private fun StatChip(text: String) {
    Box(
        modifier = Modifier
            .clip(CircleShape)
            .background(Color.Black.copy(alpha = 0.35f))
            .padding(horizontal = 10.dp, vertical = 4.dp)
    ) {
        Text(text = text, color = Color.White, fontSize = 12.sp, fontWeight = FontWeight.SemiBold)
    }
}

@Composable
private fun RoutineTab(vm: FocusViewModel) {
    val state = vm.state
    val completed = state.tasks.count { it.isCompleted }
    val progress = if (state.tasks.isEmpty()) 0f else completed.toFloat() / state.tasks.size.toFloat()

    var newTime by remember { mutableStateOf("") }
    var newTitle by remember { mutableStateOf("") }
    var newCategory by remember { mutableStateOf("1. Focus") }
    var newMins by remember { mutableStateOf("") }

    val categories = remember(state.tasks) { state.tasks.map { it.category }.distinct() }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(12.dp)
    ) {
        GlassCard(state.uiStyle) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Today's Routine", color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 16.sp)
                Text(
                    text = "${(progress * 100).toInt()}%",
                    color = Color(0xFF22C55E),
                    fontWeight = FontWeight.Bold,
                    fontSize = 14.sp
                )
            }
            LinearProgressIndicator(
                progress = { progress },
                modifier = Modifier
                    .fillMaxWidth()
                    .height(8.dp)
                    .clip(CircleShape),
                color = Color(0xFF22C55E),
                trackColor = Color.White.copy(alpha = 0.15f)
            )
            Spacer(modifier = Modifier.height(4.dp))
            Text(
                text = "$completed of ${state.tasks.size} completed • ${state.todayStudyMinutes}m focused today",
                color = Color.White.copy(alpha = 0.7f),
                fontSize = 12.sp
            )
        }

        for (cat in categories) {
            GlassCard(state.uiStyle) {
                Text(
                    text = cat,
                    color = Color.White.copy(alpha = 0.85f),
                    fontWeight = FontWeight.Bold,
                    fontSize = 14.sp
                )
                Spacer(modifier = Modifier.height(6.dp))
                for (task in state.tasks.filter { it.category == cat }) {
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .padding(vertical = 4.dp)
                            .clip(RoundedCornerShape(10.dp))
                            .background(Color.Black.copy(alpha = 0.25f))
                            .clickable { vm.toggleTask(task.id) }
                            .padding(horizontal = 10.dp, vertical = 8.dp),
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        Icon(
                            imageVector = if (task.isCompleted) Icons.Default.CheckBox else Icons.Default.CheckBoxOutlineBlank,
                            contentDescription = null,
                            tint = if (task.isCompleted) Color(0xFF22C55E) else Color.White.copy(alpha = 0.75f)
                        )
                        Spacer(modifier = Modifier.width(8.dp))
                        if (task.scheduledTime != null) {
                            Text(
                                text = task.scheduledTime,
                                color = Color(0xFF22D3EE),
                                fontSize = 12.sp,
                                fontWeight = FontWeight.SemiBold,
                                modifier = Modifier.width(66.dp)
                            )
                        }
                        Text(
                            text = task.title,
                            color = Color.White.copy(alpha = if (task.isCompleted) 0.5f else 1f),
                            textDecoration = if (task.isCompleted) TextDecoration.LineThrough else TextDecoration.None,
                            fontSize = 14.sp,
                            modifier = Modifier.weight(1f)
                        )
                        if (task.durationMinutes != null) {
                            TextButton(onClick = { vm.startTimerForTask(task) }) {
                                Text("${task.durationMinutes}m", color = Color(0xFF22D3EE), fontSize = 12.sp)
                            }
                        }
                        IconButton(onClick = { vm.deleteTask(task.id) }, modifier = Modifier.size(24.dp)) {
                            Icon(Icons.Default.Close, contentDescription = "Delete", tint = Color.White.copy(alpha = 0.45f), modifier = Modifier.size(14.dp))
                        }
                    }
                }
            }
        }

        GlassCard(state.uiStyle) {
            Text("Add Task", color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
            Spacer(modifier = Modifier.height(6.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(
                    value = newTime,
                    onValueChange = { newTime = it },
                    label = { Text("Time") },
                    singleLine = true,
                    modifier = Modifier.width(96.dp)
                )
                OutlinedTextField(
                    value = newTitle,
                    onValueChange = { newTitle = it },
                    label = { Text("Task") },
                    singleLine = true,
                    modifier = Modifier.weight(1f)
                )
            }
            Spacer(modifier = Modifier.height(6.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                OutlinedTextField(
                    value = newCategory,
                    onValueChange = { newCategory = it },
                    label = { Text("Category") },
                    singleLine = true,
                    modifier = Modifier.weight(1f)
                )
                OutlinedTextField(
                    value = newMins,
                    onValueChange = { newMins = it },
                    label = { Text("Min") },
                    singleLine = true,
                    modifier = Modifier.width(72.dp)
                )
                Button(onClick = {
                    vm.addTask(newTime, newTitle, newCategory, newMins.toIntOrNull())
                    newTime = ""
                    newTitle = ""
                    newMins = ""
                }) {
                    Icon(Icons.Default.Add, contentDescription = "Add")
                }
            }
        }

        GlassCard(state.uiStyle) {
            Text("Quick Notes", color = Color.White, fontWeight = FontWeight.SemiBold, fontSize = 14.sp)
            Spacer(modifier = Modifier.height(6.dp))
            OutlinedTextField(
                value = state.dailyNotes,
                onValueChange = { vm.updateNotes(it) },
                placeholder = { Text("Today's focus target or notes...") },
                modifier = Modifier.fillMaxWidth(),
                maxLines = 3
            )
        }
        Spacer(modifier = Modifier.height(12.dp))
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun TimerTab(vm: FocusViewModel) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState()),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.spacedBy(16.dp)
    ) {
        GlassCard(vm.state.uiStyle) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceEvenly
            ) {
                for (mode in TimerMode.entries) {
                    FilterChip(
                        selected = vm.timerMode == mode,
                        onClick = { vm.switchMode(mode) },
                        label = { Text(mode.label) }
                    )
                }
            }

            if (vm.timerMode == TimerMode.POMODORO) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.SpaceEvenly
                ) {
                    for (phase in PomodoroPhase.entries) {
                        FilterChip(
                            selected = vm.pomodoroPhase == phase,
                            onClick = {
                                vm.pomodoroPhase = phase
                                vm.resetTimerForCurrentMode()
                            },
                            label = { Text(phase.label, fontSize = 12.sp) }
                        )
                    }
                }
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally)
                ) {
                    FilterChip(
                        selected = vm.state.focusMinutesSetting == 25,
                        onClick = { vm.setPomodoroPreset(25, 5, 15) },
                        label = { Text("25/5", fontSize = 11.sp) }
                    )
                    FilterChip(
                        selected = vm.state.focusMinutesSetting == 50,
                        onClick = { vm.setPomodoroPreset(50, 10, 20) },
                        label = { Text("50/10", fontSize = 11.sp) }
                    )
                    FilterChip(
                        selected = vm.state.focusMinutesSetting == 90,
                        onClick = { vm.setPomodoroPreset(90, 15, 30) },
                        label = { Text("90/15", fontSize = 11.sp) }
                    )
                }
            } else if (vm.timerMode == TimerMode.COUNTDOWN) {
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    for (mins in listOf(10, 20, 25, 30, 45, 60)) {
                        FilterChip(
                            selected = vm.countdownMinutes == mins,
                            onClick = { vm.setCountdownPreset(mins) },
                            label = { Text("${mins}m") }
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))

            Box(contentAlignment = Alignment.Center, modifier = Modifier.fillMaxWidth()) {
                CircularProgressIndicator(
                    progress = { vm.timerProgress() },
                    modifier = Modifier.size(210.dp),
                    strokeWidth = 10.dp,
                    color = Color(0xFF22D3EE),
                    trackColor = Color.White.copy(alpha = 0.15f)
                )
                Column(horizontalAlignment = Alignment.CenterHorizontally) {
                    Text(
                        text = vm.formattedTimerString(),
                        color = Color.White,
                        fontSize = 42.sp,
                        fontWeight = FontWeight.Bold
                    )
                    if (vm.activeTaskTitle != null) {
                        Text(
                            text = vm.activeTaskTitle!!,
                            color = Color.White.copy(alpha = 0.7f),
                            fontSize = 12.sp
                        )
                    }
                }
            }

            Spacer(modifier = Modifier.height(16.dp))

            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.Center,
                verticalAlignment = Alignment.CenterVertically
            ) {
                OutlinedButton(onClick = { vm.resetTimerForCurrentMode() }) {
                    Icon(Icons.Default.Refresh, contentDescription = "Reset")
                }
                Spacer(modifier = Modifier.width(12.dp))
                Button(
                    onClick = { vm.isTimerRunning = !vm.isTimerRunning },
                    colors = ButtonDefaults.buttonColors(
                        containerColor = if (vm.isTimerRunning) Color(0xFFF97316) else Color(0xFF06B6D4)
                    )
                ) {
                    Icon(if (vm.isTimerRunning) Icons.Default.Pause else Icons.Default.PlayArrow, contentDescription = null)
                    Spacer(modifier = Modifier.width(6.dp))
                    Text(if (vm.isTimerRunning) "Pause" else "Start")
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun AmbienceTab(vm: FocusViewModel) {
    val state = vm.state
    val imagePicker = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri ->
        if (uri != null) vm.setCustomBackgroundUri(uri.toString())
    }
    val audioPicker = rememberLauncherForActivityResult(ActivityResultContracts.GetContent()) { uri ->
        if (uri != null) vm.setCustomAudioUri(uri.toString())
    }

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState()),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        GlassCard(state.uiStyle) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("UI Style & Glass Icons", color = Color.White, fontWeight = FontWeight.SemiBold)
                FilterChip(
                    selected = state.useGlassIcons,
                    onClick = { vm.toggleGlassIcons(!state.useGlassIcons) },
                    label = { Text("Glass Icons", fontSize = 12.sp) }
                )
            }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (style in UIStyle.entries) {
                    FilterChip(
                        selected = state.uiStyle == style,
                        onClick = { vm.selectUIStyle(style) },
                        label = { Text(style.label) }
                    )
                }
            }
        }

        GlassCard(state.uiStyle) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Peaceful Background", color = Color.White, fontWeight = FontWeight.SemiBold)
                TextButton(onClick = { imagePicker.launch("image/*") }) {
                    Text("Choose Image...", color = Color(0xFF22D3EE))
                }
            }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (theme in BackgroundTheme.entries) {
                    FilterChip(
                        selected = state.selectedTheme == theme,
                        onClick = {
                            if (theme == BackgroundTheme.CUSTOM_IMAGE && state.customBackgroundUri == null) {
                                imagePicker.launch("image/*")
                            } else {
                                vm.selectTheme(theme)
                            }
                        },
                        label = { Text(theme.label) }
                    )
                }
            }
            Text("Dim", color = Color.White.copy(alpha = 0.7f), fontSize = 12.sp)
            Slider(
                value = state.backgroundDimOpacity,
                onValueChange = { vm.setDimOpacity(it) },
                valueRange = 0f..0.75f
            )
        }

        GlassCard(state.uiStyle) {
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text("Focus Music / Sound", color = Color.White, fontWeight = FontWeight.SemiBold)
                TextButton(onClick = { audioPicker.launch("audio/*") }) {
                    Text("Load Audio...", color = Color(0xFF22C55E))
                }
            }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (sound in AmbientSound.entries) {
                    FilterChip(
                        selected = state.selectedSound == sound,
                        onClick = {
                            if (sound == AmbientSound.CUSTOM_AUDIO && state.customAudioUri == null) {
                                audioPicker.launch("audio/*")
                            } else {
                                vm.selectSound(sound)
                            }
                        },
                        label = { Text(sound.label) }
                    )
                }
            }
            Text("Volume", color = Color.White.copy(alpha = 0.7f), fontSize = 12.sp)
            Slider(
                value = state.soundVolume,
                onValueChange = { vm.updateVolume(it) },
                valueRange = 0f..1f
            )
        }
    }
}

@Composable
private fun GlassIconButton(
    icon: ImageVector,
    tint: Color,
    useGlass: Boolean,
    onClick: () -> Unit
) {
    Box(
        modifier = Modifier
            .size(34.dp)
            .clip(RoundedCornerShape(10.dp))
            .then(
                if (useGlass) {
                    Modifier
                        .background(
                            Brush.linearGradient(
                                listOf(tint.copy(alpha = 0.38f), tint.copy(alpha = 0.14f))
                            )
                        )
                        .border(
                            1.dp,
                            Brush.linearGradient(
                                listOf(Color.White.copy(alpha = 0.55f), Color.White.copy(alpha = 0.10f))
                            ),
                            RoundedCornerShape(10.dp)
                        )
                } else {
                    Modifier.background(Color.Black.copy(alpha = 0.25f))
                }
            )
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        Icon(icon, contentDescription = null, tint = if (useGlass) Color.White else tint, modifier = Modifier.size(18.dp))
    }
}

@Composable
private fun GlassCard(style: UIStyle = UIStyle.LIQUID_GLASS, content: @Composable () -> Unit) {
    val bgModifier = when (style) {
        UIStyle.LIQUID_GLASS -> Modifier.background(Color.White.copy(alpha = 0.10f))
        UIStyle.SOFT_AURORA -> Modifier.background(
            Brush.linearGradient(
                listOf(Color(0x2206B6D4), Color(0x229333EA))
            )
        )
        UIStyle.MINIMAL_DARK -> Modifier.background(Color.Black.copy(alpha = 0.45f))
    }
    val borderColor = if (style == UIStyle.LIQUID_GLASS) Color.White.copy(alpha = 0.26f) else Color.White.copy(alpha = 0.14f)

    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(RoundedCornerShape(16.dp))
            .then(bgModifier)
            .border(1.dp, borderColor, RoundedCornerShape(16.dp))
            .padding(14.dp)
    ) {
        content()
    }
}
