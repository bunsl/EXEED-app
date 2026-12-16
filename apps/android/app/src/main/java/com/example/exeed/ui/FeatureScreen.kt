package com.example.exeed.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.RadioButtonUnchecked
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.exeed.ui.theme.ExeedColors

@Composable
fun FeatureScreen(tab: NavTab, feature: FeatureTab) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        FeatureHeader(tab = tab, feature = feature)
        PlanCard(feature = feature)
        ReadOnlyNotice()
        Spacer(Modifier.size(2.dp))
    }
}

@Composable
private fun FeatureHeader(tab: NavTab, feature: FeatureTab) {
    val shape = RoundedCornerShape(24.dp)
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(
                Brush.linearGradient(
                    colors = listOf(ExeedColors.Surface, ExeedColors.SurfaceLow),
                ),
            )
            .border(1.dp, ExeedColors.Line, shape)
            .padding(18.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(46.dp)
                    .clip(RoundedCornerShape(15.dp))
                    .background(ExeedColors.AccentSoft)
                    .border(
                        width = 1.dp,
                        color = ExeedColors.Accent.copy(alpha = 0.24f),
                        shape = RoundedCornerShape(15.dp),
                    ),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = tab.icon,
                    contentDescription = tab.label,
                    tint = ExeedColors.Accent,
                    modifier = Modifier.size(24.dp),
                )
            }
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f)) {
                EyebrowText(feature.eyebrow)
                Text(
                    text = feature.title,
                    color = ExeedColors.TextPrimary,
                    fontSize = 24.sp,
                    fontWeight = FontWeight.Bold,
                )
            }
            Spacer(Modifier.width(8.dp))
            PhaseChip(feature.phase)
        }
        Spacer(Modifier.size(14.dp))
        Text(
            text = feature.description,
            color = ExeedColors.TextMuted,
            fontSize = 12.5.sp,
            lineHeight = 21.sp,
        )
    }
}

@Composable
private fun PlanCard(feature: FeatureTab) {
    val shape = RoundedCornerShape(18.dp)
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(ExeedColors.Surface)
            .border(1.dp, ExeedColors.Line, shape)
            .padding(horizontal = 16.dp, vertical = 15.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                EyebrowText("ROADMAP")
                Text(
                    text = "计划能力",
                    color = ExeedColors.TextPrimary,
                    fontSize = 15.sp,
                    fontWeight = FontWeight.SemiBold,
                )
            }
            Text(
                text = "尚未启用",
                modifier = Modifier
                    .clip(RoundedCornerShape(50))
                    .border(1.dp, ExeedColors.LineStrong, RoundedCornerShape(50))
                    .padding(horizontal = 8.dp, vertical = 3.dp),
                color = ExeedColors.TextMuted,
                fontSize = 10.sp,
            )
        }
        Spacer(Modifier.size(4.dp))
        feature.items.forEachIndexed { index, item ->
            if (index > 0) {
                HorizontalDivider(color = ExeedColors.Line)
            }
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 11.dp),
                verticalAlignment = Alignment.Top,
            ) {
                Icon(
                    imageVector = Icons.Rounded.RadioButtonUnchecked,
                    contentDescription = null,
                    tint = ExeedColors.TextFaint,
                    modifier = Modifier
                        .padding(top = 2.dp)
                        .size(17.dp),
                )
                Spacer(Modifier.width(10.dp))
                Text(
                    text = item,
                    color = ExeedColors.TextMuted,
                    fontSize = 12.sp,
                    lineHeight = 19.sp,
                )
            }
        }
    }
}
