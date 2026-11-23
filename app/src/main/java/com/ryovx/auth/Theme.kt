package com.ryovx.auth

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.BasicText
import androidx.compose.foundation.text.BasicTextField
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.heading
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.TextUnit
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

@Immutable
class Pal(val bg: Color, val surface: Color, val text: Color, val muted: Color, val accent: Color, val onAccent: Color, val danger: Color, val line: Color)

val DarkPal = Pal(Color(0xFF0E1116), Color(0xFF171B22), Color(0xFFEAEFF5), Color(0xFFA8B3C2), Color(0xFF5BD6C4), Color(0xFF05201C), Color(0xFFFF9C94), Color(0xFF2B323D))
val LightPal = Pal(Color(0xFFF6F8FB), Color(0xFFFFFFFF), Color(0xFF0F1722), Color(0xFF475467), Color(0xFF00695C), Color(0xFFFFFFFF), Color(0xFFB3261E), Color(0xFFD5DBE4))
val LocalPal = staticCompositionLocalOf { DarkPal }
val pal: Pal @Composable get() = LocalPal.current

@Composable
fun RyovxTheme(content: @Composable () -> Unit) {
    val p = if (isSystemInDarkTheme()) DarkPal else LightPal
    CompositionLocalProvider(LocalPal provides p) {
        Box(Modifier.fillMaxSize().background(p.bg)) { content() }
    }
}

@Composable
fun T(
    text: String, modifier: Modifier = Modifier, size: TextUnit = 16.sp, color: Color = pal.text,
    weight: FontWeight? = null, mono: Boolean = false, align: TextAlign? = null, heading: Boolean = false,
) {
    BasicText(
        text,
        modifier = if (heading) modifier.semantics { heading() } else modifier,
        style = TextStyle(
            color = color, fontSize = size, fontWeight = weight, textAlign = align ?: TextAlign.Start,
            fontFamily = if (mono) FontFamily.Monospace else null, lineHeight = size * 1.35f,
        ),
    )
}

@Composable
fun Btn(label: String, onClick: () -> Unit, modifier: Modifier = Modifier, primary: Boolean = true, danger: Boolean = false, enabled: Boolean = true) {
    val p = pal
    val bg = when { !enabled -> p.line; danger -> Color.Transparent; primary -> p.accent; else -> p.surface }
    val fg = when { !enabled -> p.muted; danger -> p.danger; primary -> p.onAccent; else -> p.text }
    Box(
        modifier.heightIn(min = 52.dp).clip(RoundedCornerShape(16.dp)).background(bg)
            .let { if (enabled) it.clickable(role = Role.Button, onClick = onClick) else it }
            .padding(horizontal = 20.dp, vertical = 12.dp),
        contentAlignment = Alignment.Center,
    ) { T(label, color = fg, weight = FontWeight.SemiBold, align = TextAlign.Center) }
}

@Composable
fun Field(
    label: String, value: String, onChange: (String) -> Unit, modifier: Modifier = Modifier,
    password: Boolean = false, mono: Boolean = false, keyboard: KeyboardType = KeyboardType.Text, singleLine: Boolean = true,
    sensitive: Boolean = false,
) {
    val p = pal
    Column(modifier.fillMaxWidth()) {
        T(label, size = 13.sp, color = p.muted, modifier = Modifier.padding(bottom = 6.dp))
        BasicTextField(
            value = value, onValueChange = onChange, singleLine = singleLine,
            textStyle = TextStyle(color = p.text, fontSize = 17.sp, fontFamily = if (mono) FontFamily.Monospace else null),
            cursorBrush = SolidColor(p.accent),
            keyboardOptions = KeyboardOptions(keyboardType = if (password || sensitive) KeyboardType.Password else keyboard, autoCorrect = false),
            visualTransformation = if (password) PasswordVisualTransformation() else VisualTransformation.None,
            modifier = Modifier.fillMaxWidth().heightIn(min = 52.dp).clip(RoundedCornerShape(14.dp)).background(p.surface)
                .padding(horizontal = 16.dp, vertical = 14.dp),
        )
    }
}

@Composable
fun TopBar(title: String, backLabel: String, onBack: (() -> Unit)?) {
    Row(Modifier.fillMaxWidth().padding(vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        if (onBack != null) {
            Box(
                Modifier.size(48.dp).clip(RoundedCornerShape(24.dp)).clickable(role = Role.Button, onClickLabel = backLabel, onClick = onBack),
                contentAlignment = Alignment.Center,
            ) { T(if (LocalLayoutDirection.current == LayoutDirection.Rtl) "›" else "‹", size = 30.sp, color = pal.accent, modifier = Modifier.semantics { contentDescription = backLabel }) }
            Spacer(Modifier.width(4.dp))
        }
        T(title, size = 24.sp, weight = FontWeight.Bold, heading = true)
    }
}
