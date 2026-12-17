package com.local.focusday

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Pause
import androidx.compose.material.icons.filled.PlayArrow
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

@Composable
fun FlipClockScreen(vm: FocusViewModel) {
    val state = vm.state
    val cal = Calendar.getInstance().apply { timeInMillis = vm.currentTimeMillis }
    val rawHour = cal.get(Calendar.HOUR_OF_DAY)
    val minute = cal.get(Calendar.MINUTE)
    val second = cal.get(Calendar.SECOND)

    val hourText = if (state.flipClock24Hour) {
        String.format(Locale.US, "%02d", rawHour)
    } else {
        val h12 = if (rawHour % 12 == 0) 12 else rawHour % 12
        String.format(Locale.US, "%02d", h12)
    }
    val minText = String.format(Locale.US, "%02d", minute)
    val secText = String.format(Locale.US, "%02d", second)
    val ampm = if (state.flipClock24Hour) null else if (rawHour >= 12) "PM" else "AM"
    val dateLabel = SimpleDateFormat("EEEE, MMM d", Locale.getDefault())
        .format(Date(vm.currentTimeMillis))
        .uppercase(Locale.getDefault())

    Box(modifier = Modifier.fillMaxSize()) {
        if (state.flipClockClassicDark) {
            Box(
                modifier = Modifier
                    .fillMaxSize()
                    .background(Color(0xFF0A0A0C))
            )
        } else {
            PeacefulBackground(
                theme = state.selectedTheme,
                customUri = state.customBackgroundUri,
                dimOpacity = maxOf(0.35f, state.backgroundDimOpacity)
            )
        }

        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(horizontal = 20.dp, vertical = 28.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.SpaceBetween
        ) {
            Text(
                text = dateLabel,
                color = Color.White.copy(alpha = 0.6f),
                fontSize = 14.sp,
                fontWeight = FontWeight.SemiBold,
                letterSpacing = 3.sp
            )

            // Split-Flap Tiles
            Column(horizontalAlignment = Alignment.CenterHorizontally) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    FlipTile(
                        text = hourText,
                        badge = ampm,
                        classicDark = state.flipClockClassicDark,
                        width = if (state.flipClockShowSeconds) 104.dp else 142.dp,
                        height = if (state.flipClockShowSeconds) 120.dp else 156.dp,
                        fontSize = if (state.flipClockShowSeconds) 58.sp else 80.sp
                    )
                    ColonDots()
                    FlipTile(
                        text = minText,
                        badge = null,
                        classicDark = state.flipClockClassicDark,
                        width = if (state.flipClockShowSeconds) 104.dp else 142.dp,
                        height = if (state.flipClockShowSeconds) 120.dp else 156.dp,
                        fontSize = if (state.flipClockShowSeconds) 58.sp else 80.sp
                    )
                    if (state.flipClockShowSeconds) {
                        ColonDots()
                        FlipTile(
                            text = secText,
                            badge = null,
                            classicDark = state.flipClockClassicDark,
                            width = 82.dp,
                            height = 120.dp,
                            fontSize = 44.sp
                        )
                    }
                }

                Spacer(modifier = Modifier.height(20.dp))

                // Active Timer Pill
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    modifier = Modifier
                        .clip(CircleShape)
                        .background(Color.White.copy(alpha = 0.08f))
                        .padding(horizontal = 16.dp, vertical = 6.dp)
                ) {
                    Text(
                        text = vm.formattedTimerString(),
                        color = Color.White.copy(alpha = 0.9f),
                        fontSize = 16.sp,
                        fontWeight = FontWeight.SemiBold
                    )
                    Spacer(modifier = Modifier.width(8.dp))
                    IconButton(
                        onClick = { vm.isTimerRunning = !vm.isTimerRunning },
                        modifier = Modifier.size(28.dp)
                    ) {
                        Icon(
                            imageVector = if (vm.isTimerRunning) Icons.Default.Pause else Icons.Default.PlayArrow,
                            contentDescription = "Toggle Timer",
                            tint = Color(0xFF22D3EE)
                        )
                    }
                }
            }

            // Bottom Controls
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .clip(RoundedCornerShape(14.dp))
                    .background(Color.Black.copy(alpha = 0.35f))
                    .padding(horizontal = 12.dp, vertical = 8.dp),
                horizontalArrangement = Arrangement.SpaceBetween,
                verticalAlignment = Alignment.CenterVertically
            ) {
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    FilterChip(
                        selected = state.flipClock24Hour,
                        onClick = { vm.toggleFlip24h(!state.flipClock24Hour) },
                        label = { Text("24h", fontSize = 12.sp) }
                    )
                    FilterChip(
                        selected = state.flipClockShowSeconds,
                        onClick = { vm.toggleFlipSeconds(!state.flipClockShowSeconds) },
                        label = { Text("Sec", fontSize = 12.sp) }
                    )
                    FilterChip(
                        selected = state.flipClockClassicDark,
                        onClick = { vm.toggleFlipClassic(!state.flipClockClassicDark) },
                        label = { Text("Matte", fontSize = 12.sp) }
                    )
                }

                OutlinedButton(
                    onClick = { vm.isFlipClockActive = false },
                    colors = ButtonDefaults.outlinedButtonColors(contentColor = Color.White)
                ) {
                    Icon(Icons.Default.Close, contentDescription = null, modifier = Modifier.size(16.dp))
                    Spacer(modifier = Modifier.width(4.dp))
                    Text("Exit", fontSize = 12.sp)
                }
            }
        }
    }
}

@Composable
private fun ColonDots() {
    Column(verticalArrangement = Arrangement.spacedBy(16.dp)) {
        Box(
            modifier = Modifier
                .size(8.dp)
                .clip(CircleShape)
                .background(Color.White.copy(alpha = 0.35f))
        )
        Box(
            modifier = Modifier
                .size(8.dp)
                .clip(CircleShape)
                .background(Color.White.copy(alpha = 0.35f))
        )
    }
}

@Composable
private fun FlipTile(
    text: String,
    badge: String?,
    classicDark: Boolean,
    width: Dp,
    height: Dp,
    fontSize: TextUnit
) {
    val bgBrush = if (classicDark) {
        Brush.verticalGradient(listOf(Color(0xFF1E1E24), Color(0xFF141418)))
    } else {
        Brush.verticalGradient(listOf(Color.White.copy(alpha = 0.18f), Color.White.copy(alpha = 0.08f)))
    }

    Box(
        modifier = Modifier
            .size(width = width, height = height)
            .clip(RoundedCornerShape(18.dp))
            .background(bgBrush)
            .border(1.dp, Color.White.copy(alpha = if (classicDark) 0.08f else 0.22f), RoundedCornerShape(18.dp)),
        contentAlignment = Alignment.Center
    ) {
        Text(
            text = text,
            color = Color(0xFFECECE8),
            fontSize = fontSize,
            fontWeight = FontWeight.Bold
        )

        // Split-flap center hinge line
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(2.5.dp)
                .background(Color.Black.copy(alpha = 0.65f))
        )

        if (badge != null) {
            Text(
                text = badge,
                color = Color.White.copy(alpha = 0.65f),
                fontSize = 12.sp,
                fontWeight = FontWeight.Bold,
                modifier = Modifier
                    .align(Alignment.TopStart)
                    .padding(10.dp)
            )
        }
    }
}
