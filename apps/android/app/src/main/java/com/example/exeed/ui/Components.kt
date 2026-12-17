package com.example.exeed.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.exeed.model.VehicleStatus
import com.example.exeed.ui.theme.ExeedColors

@Composable
fun EyebrowText(text: String) {
    Text(
        text = text.uppercase(),
        color = ExeedColors.TextMuted,
        fontSize = 10.sp,
        fontWeight = FontWeight.SemiBold,
        letterSpacing = 1.1.sp,
        lineHeight = 14.sp,
    )
}

@Composable
fun ReadOnlyNotice() {
    val shape = RoundedCornerShape(14.dp)
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(ExeedColors.NoticeBg)
            .border(1.dp, ExeedColors.Accent.copy(alpha = 0.18f), shape)
            .padding(12.dp),
        verticalAlignment = Alignment.Top,
    ) {
        Icon(
            imageVector = Icons.Rounded.Info,
            contentDescription = null,
            tint = ExeedColors.Accent,
            modifier = Modifier.size(16.dp),
        )
        Spacer(Modifier.width(8.dp))
        Text(
            text = "当前阶段只开放只读车况；未确认字段显示为未知，写操作与未验证能力保持关闭。",
            color = ExeedColors.TextMuted,
            fontSize = 11.sp,
            lineHeight = 17.sp,
        )
    }
}

@Composable
fun SourcePill(status: VehicleStatus) {
    val shape = RoundedCornerShape(50)
    Text(
        text = if (status.sample) "演示数据 · 未连接云端" else "云端数据 · 只读",
        modifier = Modifier
            .clip(shape)
            .background(ExeedColors.AccentSoft)
            .border(1.dp, ExeedColors.Accent.copy(alpha = 0.24f), shape)
            .padding(horizontal = 10.dp, vertical = 4.dp),
        color = ExeedColors.Accent,
        fontSize = 10.5.sp,
        lineHeight = 16.sp,
    )
}

@Composable
fun PhaseChip(text: String) {
    val shape = RoundedCornerShape(50)
    Text(
        text = text,
        modifier = Modifier
            .clip(shape)
            .background(ExeedColors.AccentSoft)
            .border(1.dp, ExeedColors.Accent.copy(alpha = 0.25f), shape)
            .padding(horizontal = 8.dp, vertical = 4.dp),
        color = ExeedColors.Accent,
        fontSize = 9.5.sp,
        fontFamily = FontFamily.Monospace,
        fontWeight = FontWeight.Medium,
        maxLines = 1,
    )
}
