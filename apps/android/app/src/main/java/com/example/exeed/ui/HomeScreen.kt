package com.example.exeed.ui

import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.BatteryChargingFull
import androidx.compose.material.icons.rounded.LocationOn
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.LockOpen
import androidx.compose.material.icons.rounded.Thermostat
import androidx.compose.material.icons.rounded.TireRepair
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.exeed.R
import com.example.exeed.model.VehicleStatus
import com.example.exeed.ui.theme.ExeedColors
import com.example.exeed.util.compactNumber
import com.example.exeed.util.formatNumber
import com.example.exeed.util.kpaToBar
import com.example.exeed.util.relativeTime

@Composable
fun HomeScreen(status: VehicleStatus, onOpenControl: () -> Unit) {
    val windowValues = listOf(
        status.windows.frontLeft,
        status.windows.frontRight,
        status.windows.rearLeft,
        status.windows.rearRight,
    )
    val openWindowCount = windowValues.count { it != null && it > 0 }
    val windowsText = when {
        windowValues.any { it == null } -> "车窗状态未知"
        openWindowCount == 0 -> "车窗全关"
        else -> "$openWindowCount 扇车窗未关"
    }
    val trunkClosed: Boolean? = when (status.doors.trunk) {
        "closed" -> true
        "open" -> false
        else -> null
    }
    val fuelText = status.battery.fuelPct?.let { " · 油量 $it%" } ?: ""

    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Row {
            SourcePill(status)
        }

        HeroCard(
            status = status,
            windowsText = windowsText,
            trunkClosed = trunkClosed,
            fuelText = fuelText,
            onOpenControl = onOpenControl,
        )

        SummaryGrid(
            status = status,
            windowsText = windowsText,
            trunkClosed = trunkClosed,
        )

        LocationCard(status = status)
        ReadOnlyNotice()
        Spacer(Modifier.height(2.dp))
    }
}

@Composable
private fun SourcePill(status: VehicleStatus) {
    val shape = RoundedCornerShape(50)
    Text(
        text = if (status.sample) "演示数据 · 云端只读接入见 v0.2" else "云端数据 · 只读",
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
private fun HeroCard(
    status: VehicleStatus,
    windowsText: String,
    trunkClosed: Boolean?,
    fuelText: String,
    onOpenControl: () -> Unit,
) {
    val shape = RoundedCornerShape(24.dp)
    val locked = status.doors.locked
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(
                Brush.linearGradient(
                    colors = listOf(ExeedColors.HeroTop, ExeedColors.SurfaceLow),
                ),
            )
            .border(
                width = 1.dp,
                color = ExeedColors.Accent.copy(alpha = 0.25f),
                shape = shape,
            )
            .padding(16.dp),
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.SpaceBetween,
            verticalAlignment = Alignment.Top,
        ) {
            MetricBlock(
                label = "综合续航",
                value = status.battery.rangeTotalKm?.let { formatNumber(it) } ?: "--",
                unit = "km",
            )
            MetricBlock(
                label = "动力电池",
                value = status.battery.soc?.toString() ?: "--",
                unit = "%",
                alignEnd = true,
            )
        }

        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(166.dp),
            contentAlignment = Alignment.Center,
        ) {
            Image(
                painter = painterResource(R.drawable.car_sketch),
                contentDescription = "车辆侧面线稿示意图",
                contentScale = ContentScale.Fit,
                modifier = Modifier
                    .fillMaxWidth()
                    .height(158.dp),
            )
            val lockBackground = when (locked) {
                true -> ExeedColors.Accent
                false -> ExeedColors.Warn
                null -> ExeedColors.SurfaceHigh
            }
            val lockTint = when (locked) {
                true -> ExeedColors.OnAccent
                false -> ExeedColors.OnWarn
                null -> ExeedColors.TextMuted
            }
            Box(
                modifier = Modifier
                    .offset(y = 8.dp)
                    .size(42.dp)
                    .clip(CircleShape)
                    .background(lockBackground),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = if (locked == false) Icons.Rounded.LockOpen else Icons.Rounded.Lock,
                    contentDescription = when (locked) {
                        true -> "车辆已锁定"
                        false -> "车辆未锁定"
                        null -> "门锁状态未知"
                    },
                    tint = lockTint,
                    modifier = Modifier.size(19.dp),
                )
            }
        }

        Row(
            modifier = Modifier.fillMaxWidth(),
            horizontalArrangement = Arrangement.spacedBy(7.dp),
        ) {
            StatusPill(
                text = when (locked) {
                    true -> "已上锁"
                    false -> "未上锁"
                    null -> "门锁未知"
                },
                isGood = locked,
                modifier = Modifier.weight(1f),
            )
            StatusPill(
                text = windowsText,
                isGood = when (windowsText) {
                    "车窗全关" -> true
                    "车窗状态未知" -> null
                    else -> false
                },
                modifier = Modifier.weight(1f),
            )
            StatusPill(
                text = when (trunkClosed) {
                    true -> "后备箱已关"
                    false -> "后备箱开启"
                    null -> "后备箱未知"
                },
                isGood = trunkClosed,
                modifier = Modifier.weight(1f),
            )
        }

        Spacer(Modifier.height(12.dp))
        HorizontalDivider(color = ExeedColors.Line)
        Spacer(Modifier.height(10.dp))

        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            Text(
                text = buildString {
                    val parts = buildList {
                        status.climate.cabinTempC?.let { add("车内 ${compactNumber(it)}°C") }
                        status.climate.outsideTempC?.let { add("车外 ${compactNumber(it)}°C") }
                        status.climate.targetTempC?.let { add("设定 ${compactNumber(it)}°C") }
                    }
                    append(if (parts.isEmpty()) "温控数据待接入" else parts.joinToString(" · "))
                    append(fuelText)
                },
                color = ExeedColors.TextMuted,
                fontSize = 11.sp,
                lineHeight = 16.sp,
                modifier = Modifier.weight(1f),
            )
            Spacer(Modifier.width(10.dp))
            Text(
                text = "控车面板 >",
                color = ExeedColors.Accent,
                fontSize = 11.sp,
                fontWeight = FontWeight.SemiBold,
                modifier = Modifier
                    .clip(RoundedCornerShape(8.dp))
                    .clickable(onClick = onOpenControl)
                    .padding(horizontal = 3.dp, vertical = 4.dp),
            )
        }
    }
}

@Composable
private fun MetricBlock(
    label: String,
    value: String,
    unit: String,
    alignEnd: Boolean = false,
) {
    Column(horizontalAlignment = if (alignEnd) Alignment.End else Alignment.Start) {
        EyebrowText(label)
        Spacer(Modifier.height(5.dp))
        Row(verticalAlignment = Alignment.Bottom) {
            Text(
                text = value,
                color = ExeedColors.TextPrimary,
                fontSize = 38.sp,
                fontWeight = FontWeight.Bold,
                fontFamily = FontFamily.Monospace,
                lineHeight = 42.sp,
            )
            Spacer(Modifier.width(5.dp))
            Text(
                text = unit,
                color = ExeedColors.TextMuted,
                fontSize = 12.sp,
                modifier = Modifier.padding(bottom = 5.dp),
            )
        }
    }
}

@Composable
private fun StatusPill(
    text: String,
    isGood: Boolean?,
    modifier: Modifier = Modifier,
) {
    val shape = RoundedCornerShape(50)
    val backgroundColor = when (isGood) {
        true -> ExeedColors.AccentSoft
        false -> ExeedColors.Warn.copy(alpha = 0.11f)
        null -> ExeedColors.SurfaceHigh
    }
    val borderColor = when (isGood) {
        true -> ExeedColors.Accent.copy(alpha = 0.25f)
        false -> ExeedColors.Warn.copy(alpha = 0.28f)
        null -> ExeedColors.LineStrong
    }
    val textColor = when (isGood) {
        true -> ExeedColors.Accent
        false -> ExeedColors.Warn
        null -> ExeedColors.TextMuted
    }
    Text(
        text = text,
        modifier = modifier
            .clip(shape)
            .background(backgroundColor)
            .border(
                width = 1.dp,
                color = borderColor,
                shape = shape,
            )
            .padding(horizontal = 4.dp, vertical = 8.dp),
        color = textColor,
        fontSize = 11.sp,
        lineHeight = 14.sp,
        textAlign = androidx.compose.ui.text.style.TextAlign.Center,
        maxLines = 1,
    )
}

@Composable
private fun SummaryGrid(
    status: VehicleStatus,
    windowsText: String,
    trunkClosed: Boolean?,
) {
    val chargingDetail = when {
        status.charging.charging == true -> "充电中"
        status.charging.plugged == true -> "已插枪 · 未充电"
        status.charging.plugged == false -> "未插枪"
        status.charging.charging == false -> "未充电"
        else -> "充电状态未知"
    }
    val climateDetail = buildString {
        val parts = buildList {
            status.climate.targetTempC?.let { add("设定 ${compactNumber(it)}°C") }
            when (status.climate.on) {
                true -> add(status.climate.fanLevel?.let { "风量 $it 档" } ?: "空调开启")
                false -> add("空调关闭")
                null -> Unit
            }
        }
        append(if (parts.isEmpty()) "空调状态未知" else parts.joinToString(" · "))
    }
    val fl = status.tires.fl
    val pressure = when {
        fl == null -> "--"
        status.tires.unit == "kpa" -> "${kpaToBar(fl)} bar"
        else -> "${compactNumber(fl)} ${status.tires.unit}"
    }
    val locked = status.doors.locked

    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            StatTile(
                icon = Icons.Rounded.BatteryChargingFull,
                label = "纯电续航",
                value = status.battery.rangeEvKm?.let { formatNumber(it) } ?: "--",
                unit = "km",
                detail = chargingDetail,
                modifier = Modifier.weight(1f),
            )
            StatTile(
                icon = Icons.Rounded.Thermostat,
                label = "车内温度",
                value = status.climate.cabinTempC?.let { compactNumber(it) } ?: "--",
                unit = "°C",
                detail = climateDetail,
                modifier = Modifier.weight(1f),
            )
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
            StatTile(
                icon = Icons.Rounded.TireRepair,
                label = "四轮胎压",
                value = pressure,
                unit = null,
                detail = when (status.tires.warning) {
                    true -> "胎压告警，请检查"
                    false -> "四轮胎压正常"
                    null -> "胎压状态未知"
                },
                modifier = Modifier.weight(1f),
            )
            StatTile(
                icon = if (locked == false) Icons.Rounded.LockOpen else Icons.Rounded.Lock,
                label = "门锁状态",
                value = when (locked) {
                    true -> "已锁定"
                    false -> "未锁定"
                    null -> "状态未知"
                },
                unit = null,
                detail = "$windowsText · " + when (trunkClosed) {
                    true -> "后备箱已关"
                    false -> "后备箱开启"
                    null -> "后备箱状态未知"
                },
                modifier = Modifier.weight(1f),
            )
        }
    }
}

@Composable
private fun StatTile(
    icon: ImageVector,
    label: String,
    value: String,
    unit: String?,
    detail: String,
    modifier: Modifier = Modifier,
) {
    val shape = RoundedCornerShape(18.dp)
    Column(
        modifier = modifier
            .clip(shape)
            .background(
                Brush.linearGradient(
                    colors = listOf(ExeedColors.Surface, ExeedColors.SurfaceLow),
                ),
            )
            .border(1.dp, ExeedColors.Line, shape)
            .padding(13.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Box(
                modifier = Modifier
                    .size(28.dp)
                    .clip(RoundedCornerShape(9.dp))
                    .background(ExeedColors.AccentSoft),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = icon,
                    contentDescription = null,
                    tint = ExeedColors.Accent,
                    modifier = Modifier.size(17.dp),
                )
            }
            Spacer(Modifier.width(8.dp))
            Text(
                text = label,
                color = ExeedColors.TextMuted,
                fontSize = 11.5.sp,
                maxLines = 1,
            )
        }
        Spacer(Modifier.height(12.dp))
        Row(verticalAlignment = Alignment.Bottom) {
            Text(
                text = value,
                color = ExeedColors.TextPrimary,
                fontSize = 22.sp,
                fontWeight = FontWeight.Bold,
                fontFamily = FontFamily.Monospace,
                lineHeight = 26.sp,
            )
            if (unit != null) {
                Spacer(Modifier.width(3.dp))
                Text(
                    text = unit,
                    color = ExeedColors.TextMuted,
                    fontSize = 11.sp,
                    modifier = Modifier.padding(bottom = 3.dp),
                )
            }
        }
        Spacer(Modifier.height(5.dp))
        Text(
            text = detail,
            color = ExeedColors.TextMuted,
            fontSize = 11.sp,
            lineHeight = 15.sp,
        )
    }
}

@Composable
private fun LocationCard(status: VehicleStatus) {
    val shape = RoundedCornerShape(18.dp)
    val hasCoordinates = status.location.lat != null && status.location.lng != null
    val address = status.location.address
        ?: if (hasCoordinates) "位置已上报" else "暂无位置数据"
    val detail = buildList {
        status.location.parkingSpot?.let { add(it) }
        status.location.updatedAt?.let { add("更新于 ${relativeTime(it)}") }
    }.joinToString(" · ").ifEmpty { "等待位置数据" }
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(ExeedColors.Surface)
            .border(1.dp, ExeedColors.Line, shape)
            .padding(13.dp),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Box(
            modifier = Modifier
                .size(38.dp)
                .clip(RoundedCornerShape(12.dp))
                .background(ExeedColors.AccentBlue.copy(alpha = 0.12f)),
            contentAlignment = Alignment.Center,
        ) {
            Icon(
                imageVector = Icons.Rounded.LocationOn,
                contentDescription = null,
                tint = ExeedColors.AccentBlue,
                modifier = Modifier.size(20.dp),
            )
        }
        Spacer(Modifier.width(12.dp))
        Column(Modifier.weight(1f)) {
            EyebrowText(if (status.sample) "示例位置" else "车辆位置")
            Spacer(Modifier.height(2.dp))
            Text(
                text = address,
                color = ExeedColors.TextPrimary,
                fontSize = 12.5.sp,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1,
            )
            Spacer(Modifier.height(2.dp))
            Text(
                text = detail,
                color = ExeedColors.TextMuted,
                fontSize = 11.sp,
            )
        }
    }
}
