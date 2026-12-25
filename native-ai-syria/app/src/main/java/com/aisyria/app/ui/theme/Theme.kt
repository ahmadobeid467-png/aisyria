package com.aisyria.app.ui.theme

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

val SyriaGreen = Color(0xFF0B6E4F)
val SyriaGreenLight = Color(0xFF3FB68B)
val SyriaRed = Color(0xFFC8102E)
val SyriaCream = Color(0xFFF7F5EF)
val SyriaInkSoft = Color(0xFF5F6B63)

private val LightColors = lightColorScheme(
    primary = SyriaGreen,
    onPrimary = Color.White,
    secondary = SyriaRed,
    onSecondary = Color.White,
    background = SyriaCream,
    onBackground = Color(0xFF0A0A0A),
    surface = Color.White,
    onSurface = Color(0xFF0A0A0A),
    surfaceVariant = Color(0xFFE9EFEA),
    onSurfaceVariant = SyriaInkSoft,
    outline = Color(0xFFD5DCD6),
    error = SyriaRed,
    onError = Color.White
)

private val DarkColors = darkColorScheme(
    primary = SyriaGreenLight,
    onPrimary = Color(0xFF003824),
    secondary = Color(0xFFFF6B7F),
    onSecondary = Color(0xFF3A0010),
    background = Color(0xFF0B0F0D),
    onBackground = Color(0xFFF2F5F2),
    surface = Color(0xFF121815),
    onSurface = Color(0xFFF2F5F2),
    surfaceVariant = Color(0xFF1D2621),
    onSurfaceVariant = Color(0xFFB9C7BE),
    outline = Color(0xFF33423A),
    error = Color(0xFFFF6B7F),
    onError = Color(0xFF3A0010)
)

@Composable
fun AISyriaTheme(themeMode: String, content: @Composable () -> Unit) {
    val dark = when (themeMode) {
        "dark" -> true
        "light" -> false
        else -> isSystemInDarkTheme()
    }
    MaterialTheme(
        colorScheme = if (dark) DarkColors else LightColors,
        content = content
    )
}
