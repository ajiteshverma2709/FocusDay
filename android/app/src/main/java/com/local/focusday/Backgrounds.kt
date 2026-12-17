package com.local.focusday

import android.graphics.BitmapFactory
import android.net.Uri
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import kotlin.math.cos
import kotlin.math.sin

@Composable
fun PeacefulBackground(
    theme: BackgroundTheme,
    customUri: String?,
    dimOpacity: Float
) {
    val context = LocalContext.current
    val customBitmap = remember(customUri) {
        if (customUri.isNullOrBlank()) null
        else runCatching {
            context.contentResolver.openInputStream(Uri.parse(customUri))?.use { stream ->
                BitmapFactory.decodeStream(stream)?.asImageBitmap()
            }
        }.getOrNull()
    }

    Box(modifier = Modifier.fillMaxSize()) {
        if (theme == BackgroundTheme.CUSTOM_IMAGE && customBitmap != null) {
            Image(
                bitmap = customBitmap,
                contentDescription = null,
                contentScale = ContentScale.Crop,
                modifier = Modifier.fillMaxSize()
            )
        } else {
            ScenicCanvas(theme = theme)
        }

        Box(
            modifier = Modifier
                .fillMaxSize()
                .background(Color.Black.copy(alpha = dimOpacity.coerceIn(0f, 0.85f)))
        )
    }
}

@Composable
private fun ScenicCanvas(theme: BackgroundTheme) {
    val gradientColors = when (theme) {
        BackgroundTheme.MISTY_FOREST -> listOf(Color(0xFF17292E), Color(0xFF24403D), Color(0xFF121F21))
        BackgroundTheme.COZY_SUNSET -> listOf(Color(0xFF291F47), Color(0xFF8C4259), Color(0xFFE07D4F))
        BackgroundTheme.STARRY_NIGHT -> listOf(Color(0xFF080D21), Color(0xFF121C3D), Color(0xFF0A0F24))
        BackgroundTheme.RAINY_WINDOW -> listOf(Color(0xFF121A29), Color(0xFF1F2B3D), Color(0xFF0F1421))
        BackgroundTheme.ZEN_SLATE, BackgroundTheme.CUSTOM_IMAGE -> listOf(Color(0xFF1A1C24), Color(0xFF262B36))
    }

    Canvas(
        modifier = Modifier
            .fillMaxSize()
            .background(Brush.verticalGradient(gradientColors))
    ) {
        val w = size.width
        val h = size.height

        fun drawHills(baseY: Float, amp: Float, seed: Int, color: Color) {
            val path = Path().apply {
                moveTo(0f, h)
                val steps = 16
                for (i in 0..steps) {
                    val t = i / steps.toFloat()
                    val wave = sin(t * Math.PI * 3.0 + seed).toFloat() * 0.5f +
                        cos(t * Math.PI * 5.0 + seed * 2).toFloat() * 0.5f
                    lineTo(t * w, h * (baseY + wave * amp))
                }
                lineTo(w, h)
                close()
            }
            drawPath(path, color = color)
        }

        when (theme) {
            BackgroundTheme.MISTY_FOREST -> {
                drawHills(0.60f, 0.06f, 1, Color(0xB3142E2B))
                drawHills(0.72f, 0.05f, 3, Color(0xD90D211F))
                drawHills(0.84f, 0.04f, 7, Color(0xFF081414))
            }
            BackgroundTheme.COZY_SUNSET -> {
                drawCircle(
                    color = Color(0xBFFFCF8C),
                    radius = minOf(w, h) * 0.14f,
                    center = Offset(w * 0.68f, h * 0.36f)
                )
                drawHills(0.66f, 0.06f, 2, Color(0xCC381F3B))
                drawHills(0.80f, 0.04f, 5, Color(0xFF1F1226))
            }
            BackgroundTheme.STARRY_NIGHT -> {
                for (i in 0 until 75) {
                    val fx = ((i * 73 + 19) % 997) / 997f
                    val fy = ((i * 137 + 41) % 701) / 900f
                    val r = ((i % 3) + 1) * 1.4f
                    val alpha = 0.25f + (i % 5) * 0.14f
                    drawCircle(Color.White.copy(alpha = alpha), radius = r, center = Offset(fx * w, fy * h))
                }
                drawHills(0.80f, 0.05f, 4, Color(0xFF050817))
            }
            BackgroundTheme.RAINY_WINDOW -> {
                for (i in 0 until 14) {
                    val x = ((i * 193 + 50) % 900) / 900f * w
                    val y = ((i * 271 + 90) % 700) / 700f * h
                    val r = 24f + (i % 5) * 14f
                    drawCircle(Color(0x22FFA726), radius = r, center = Offset(x, y))
                }
            }
            BackgroundTheme.ZEN_SLATE, BackgroundTheme.CUSTOM_IMAGE -> Unit
        }
    }
}
