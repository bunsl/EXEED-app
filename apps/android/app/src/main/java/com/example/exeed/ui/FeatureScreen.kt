package com.example.exeed.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.BarChart
import androidx.compose.material.icons.rounded.BatteryChargingFull
import androidx.compose.material.icons.rounded.CheckCircle
import androidx.compose.material.icons.rounded.DirectionsCar
import androidx.compose.material.icons.rounded.Info
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.LockOpen
import androidx.compose.material.icons.rounded.LocationOn
import androidx.compose.material.icons.rounded.RadioButtonUnchecked
import androidx.compose.material.icons.rounded.Shield
import androidx.compose.material.icons.rounded.Thermostat
import androidx.compose.material.icons.rounded.TireRepair
import androidx.compose.material.icons.rounded.VpnKey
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
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.exeed.model.TelemetryField
import com.example.exeed.model.VehicleStatus
import com.example.exeed.model.VehicleSummary
import com.example.exeed.ui.theme.ExeedColors
import com.example.exeed.util.compactNumber
import com.example.exeed.util.formatNumber
import com.example.exeed.util.relativeTime
import java.util.Locale

private enum class ValueTone {
    NORMAL,
    MUTED,
    ACCENT,
    BLUE,
    WARN,
}

private data class MetricSpec(
    val label: String,
    val value: String,
    val unit: String? = null,
    val tone: ValueTone = ValueTone.NORMAL,
)

private data class DetailSpec(
    val label: String,
    val value: String,
    val tone: ValueTone = ValueTone.NORMAL,
)

private data class CapabilitySpec(
    val label: String,
    val detail: String,
    val available: Boolean,
)

@Composable
fun FeatureScreen(
    tab: NavTab,
    feature: FeatureTab,
    vehicle: VehicleSummary,
    status: VehicleStatus,
) {
    Column(
        modifier = Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(horizontal = 16.dp, vertical = 14.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Row { SourcePill(status) }
        FeatureHeader(tab = tab, feature = feature)

        when (tab.label) {
            "控车" -> ControlPage(status)
            "充电" -> ChargingPage(status)
            "报告" -> ReportPage(status)
            "钥匙" -> KeyPage(vehicle, status)
            "安防" -> SecurityPage(status)
        }

        ReadOnlyNotice()
        Spacer(Modifier.height(2.dp))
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
private fun FeatureSection(
    title: String,
    subtitle: String? = null,
    content: @Composable ColumnScope.() -> Unit,
) {
    Column(verticalArrangement = Arrangement.spacedBy(9.dp)) {
        Column {
            Text(
                text = title,
                color = ExeedColors.TextPrimary,
                fontSize = 14.sp,
                fontWeight = FontWeight.SemiBold,
            )
            if (subtitle != null) {
                Spacer(Modifier.height(2.dp))
                Text(
                    text = subtitle,
                    color = ExeedColors.TextMuted,
                    fontSize = 11.sp,
                    lineHeight = 16.sp,
                )
            }
        }
        content()
    }
}

@Composable
private fun MetricGrid(metrics: List<MetricSpec>) {
    Column(
        modifier = Modifier.fillMaxWidth(),
        verticalArrangement = Arrangement.spacedBy(10.dp),
    ) {
        metrics.chunked(2).forEach { row ->
            Row(
                modifier = Modifier.fillMaxWidth(),
                horizontalArrangement = Arrangement.spacedBy(10.dp),
            ) {
                row.forEach { metric ->
                    MetricTile(metric = metric, modifier = Modifier.weight(1f))
                }
                if (row.size == 1) {
                    Spacer(Modifier.weight(1f))
                }
            }
        }
    }
}

@Composable
private fun MetricTile(metric: MetricSpec, modifier: Modifier = Modifier) {
    val shape = RoundedCornerShape(18.dp)
    Column(
        modifier = modifier
            .clip(shape)
            .background(ExeedColors.Surface)
            .border(1.dp, ExeedColors.Line, shape)
            .padding(13.dp),
    ) {
        Text(
            text = metric.label,
            color = ExeedColors.TextMuted,
            fontSize = 11.sp,
            lineHeight = 15.sp,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis,
        )
        Spacer(Modifier.height(10.dp))
        Row(verticalAlignment = Alignment.Bottom) {
            Text(
                text = metric.value,
                color = toneColor(metric.tone),
                fontSize = 21.sp,
                fontWeight = FontWeight.Bold,
                fontFamily = FontFamily.Monospace,
                lineHeight = 25.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis,
            )
            if (metric.unit != null) {
                Spacer(Modifier.width(4.dp))
                Text(
                    text = metric.unit,
                    color = ExeedColors.TextMuted,
                    fontSize = 10.5.sp,
                    modifier = Modifier.padding(bottom = 3.dp),
                )
            }
        }
    }
}

@Composable
private fun DetailsCard(rows: List<DetailSpec>) {
    val shape = RoundedCornerShape(18.dp)
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(ExeedColors.Surface)
            .border(1.dp, ExeedColors.Line, shape)
            .padding(horizontal = 14.dp, vertical = 2.dp),
    ) {
        rows.forEachIndexed { index, row ->
            if (index > 0) {
                HorizontalDivider(color = ExeedColors.Line)
            }
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 11.dp),
                verticalAlignment = Alignment.Top,
            ) {
                Text(
                    text = row.label,
                    color = ExeedColors.TextMuted,
                    fontSize = 11.5.sp,
                    lineHeight = 16.sp,
                    modifier = Modifier.weight(1f),
                )
                Spacer(Modifier.width(14.dp))
                Text(
                    text = row.value,
                    color = toneColor(row.tone),
                    fontSize = 12.sp,
                    lineHeight = 16.sp,
                    fontWeight = FontWeight.Medium,
                    textAlign = TextAlign.End,
                    maxLines = 2,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1.25f),
                )
            }
        }
    }
}

@Composable
private fun CapabilityCard(items: List<CapabilitySpec>) {
    val shape = RoundedCornerShape(18.dp)
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(ExeedColors.Surface)
            .border(1.dp, ExeedColors.Line, shape)
            .padding(horizontal = 14.dp, vertical = 2.dp),
    ) {
        items.forEachIndexed { index, item ->
            if (index > 0) {
                HorizontalDivider(color = ExeedColors.Line)
            }
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(vertical = 11.dp),
                verticalAlignment = Alignment.CenterVertically,
            ) {
                Icon(
                    imageVector = if (item.available) Icons.Rounded.CheckCircle else Icons.Rounded.RadioButtonUnchecked,
                    contentDescription = if (item.available) "已接入" else "未接入",
                    tint = if (item.available) ExeedColors.Accent else ExeedColors.TextFaint,
                    modifier = Modifier.size(18.dp),
                )
                Spacer(Modifier.width(10.dp))
                Column(Modifier.weight(1f)) {
                    Text(
                        text = item.label,
                        color = ExeedColors.TextPrimary,
                        fontSize = 12.sp,
                        fontWeight = FontWeight.Medium,
                    )
                    Text(
                        text = item.detail,
                        color = ExeedColors.TextMuted,
                        fontSize = 10.5.sp,
                        lineHeight = 15.sp,
                    )
                }
            }
        }
    }
}

@Composable
private fun EmptyPanel(
    icon: ImageVector,
    title: String,
    message: String,
) {
    val shape = RoundedCornerShape(18.dp)
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(ExeedColors.NoticeBg)
            .border(1.dp, ExeedColors.Accent.copy(alpha = 0.18f), shape)
            .padding(14.dp),
        verticalAlignment = Alignment.Top,
    ) {
        Box(
            modifier = Modifier
                .size(34.dp)
                .clip(RoundedCornerShape(11.dp))
                .background(ExeedColors.AccentSoft),
            contentAlignment = Alignment.Center,
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = ExeedColors.Accent,
                modifier = Modifier.size(18.dp),
            )
        }
        Spacer(Modifier.width(11.dp))
        Column(Modifier.weight(1f)) {
            Text(
                text = title,
                color = ExeedColors.TextPrimary,
                fontSize = 12.5.sp,
                fontWeight = FontWeight.SemiBold,
            )
            Spacer(Modifier.height(3.dp))
            Text(
                text = message,
                color = ExeedColors.TextMuted,
                fontSize = 11.sp,
                lineHeight = 17.sp,
            )
        }
    }
}

@Composable
private fun GatePanel(text: String) {
    val shape = RoundedCornerShape(16.dp)
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(ExeedColors.Surface)
            .border(1.dp, ExeedColors.Line, shape)
            .padding(13.dp),
        verticalAlignment = Alignment.Top,
    ) {
        Icon(
            imageVector = Icons.Rounded.Lock,
            contentDescription = null,
            tint = ExeedColors.TextMuted,
            modifier = Modifier.size(16.dp),
        )
        Spacer(Modifier.width(9.dp))
        Text(
            text = text,
            color = ExeedColors.TextMuted,
            fontSize = 11.sp,
            lineHeight = 17.sp,
        )
    }
}

@Composable
private fun ChargeProgress(soc: Int?) {
    val safeSoc = soc?.coerceIn(0, 100)
    val shape = RoundedCornerShape(18.dp)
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
            .padding(14.dp),
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.Bottom,
        ) {
            Column(Modifier.weight(1f)) {
                EyebrowText("POWER BATTERY")
                Spacer(Modifier.height(3.dp))
                Text(
                    text = "动力电池",
                    color = ExeedColors.TextPrimary,
                    fontSize = 12.5.sp,
                    fontWeight = FontWeight.Medium,
                )
            }
            Text(
                text = safeSoc?.let { "$it%" } ?: "--",
                color = if (safeSoc == null) ExeedColors.TextMuted else ExeedColors.TextPrimary,
                fontSize = 30.sp,
                fontWeight = FontWeight.Bold,
                fontFamily = FontFamily.Monospace,
            )
        }
        Spacer(Modifier.height(12.dp))
        Box(
            modifier = Modifier
                .fillMaxWidth()
                .height(9.dp)
                .clip(RoundedCornerShape(50))
                .background(ExeedColors.SurfaceHigh),
        ) {
            if (safeSoc != null && safeSoc > 0) {
                Box(
                    modifier = Modifier
                        .fillMaxWidth(safeSoc / 100f)
                        .fillMaxHeight()
                        .background(
                            Brush.horizontalGradient(
                                colors = listOf(ExeedColors.Accent, ExeedColors.AccentBlue),
                            ),
                        ),
                )
            }
        }
        Spacer(Modifier.height(7.dp))
        Text(
            text = if (safeSoc == null) "SOC 未提供" else "剩余电量 $safeSoc%",
            color = ExeedColors.TextMuted,
            fontSize = 10.5.sp,
        )
    }
}

@Composable
private fun ControlPage(status: VehicleStatus) {
    val locked = status.doors.locked
    val windows = listOf(
        status.windows.frontLeft,
        status.windows.frontRight,
        status.windows.rearLeft,
        status.windows.rearRight,
    )
    val windowSummary = when {
        windows.any { it == null } -> "未知"
        windows.all { it == 0 } -> "全关"
        else -> "${windows.count { it != null && it > 0 }} 扇未关"
    }
    val windowTone = when {
        windows.any { it == null } -> ValueTone.MUTED
        windows.all { it == 0 } -> ValueTone.ACCENT
        else -> ValueTone.WARN
    }
    val trunk = status.doors.trunk
    val sunroof = status.sunroof.openPct

    Column(verticalArrangement = Arrangement.spacedBy(18.dp)) {
        FeatureSection(
            title = "驾驶与里程",
            subtitle = "总里程、挡位、车速与高压状态来自已确认的只读字段。",
        ) {
            MetricGrid(telemetryMetrics(status, "drive"))
        }

        FeatureSection("车身状态") {
            MetricGrid(
                listOf(
                    MetricSpec(
                        label = "门锁",
                        value = lockText(locked),
                        tone = lockTone(locked),
                    ),
                    MetricSpec(
                        label = "车窗",
                        value = windowSummary,
                        tone = windowTone,
                    ),
                    MetricSpec(
                        label = "后备箱",
                        value = trunkText(trunk),
                        tone = trunkTone(trunk),
                    ),
                    MetricSpec(
                        label = "天窗",
                        value = sunroof?.let { if (it == 0) "关闭" else "$it%" } ?: "未知",
                        tone = if (sunroof == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                ),
            )
            DetailsCard(
                listOf(
                    DetailSpec("左前门", doorText(status.doors.frontLeft)),
                    DetailSpec("右前门", doorText(status.doors.frontRight)),
                    DetailSpec("左后门", doorText(status.doors.rearLeft)),
                    DetailSpec("右后门", doorText(status.doors.rearRight)),
                    DetailSpec("前机舱", doorText(status.doors.hood)),
                    DetailSpec("儿童锁", boolText(status.doors.childLock, "已启用", "未启用")),
                    DetailSpec("天窗遮阳帘", percentText(status.sunroof.shadePct)),
                ),
            )
        }

        FeatureSection("空调与舒适") {
            MetricGrid(
                listOf(
                    MetricSpec(
                        label = "空调",
                        value = boolText(status.climate.on, "开启", "关闭"),
                        tone = when (status.climate.on) {
                            true -> ValueTone.ACCENT
                            false -> ValueTone.NORMAL
                            null -> ValueTone.MUTED
                        },
                    ),
                    MetricSpec(
                        label = "设定温度",
                        value = numberText(status.climate.targetTempC),
                        unit = "°C",
                        tone = if (status.climate.targetTempC == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "车内温度",
                        value = numberText(status.climate.cabinTempC),
                        unit = "°C",
                        tone = if (status.climate.cabinTempC == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "车外温度",
                        value = numberText(status.climate.outsideTempC),
                        unit = "°C",
                        tone = if (status.climate.outsideTempC == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                ),
            )
            DetailsCard(
                listOf(
                    DetailSpec("风量", status.climate.fanLevel?.let { "$it 档" } ?: "未知"),
                    DetailSpec("模式", status.climate.mode ?: "未知"),
                    DetailSpec("前挡除雾", boolText(status.climate.defrost, "开启", "关闭")),
                    DetailSpec("内循环", boolText(status.climate.recirculation, "开启", "关闭")),
                    DetailSpec("主驾座椅加热", seatLevelText(status.climate.seatHeatDriver)),
                    DetailSpec("主驾座椅通风", seatLevelText(status.climate.seatVentDriver)),
                    DetailSpec("副驾座椅加热", seatLevelText(status.climate.seatHeatPassenger)),
                    DetailSpec("副驾座椅通风", seatLevelText(status.climate.seatVentPassenger)),
                    DetailSpec("方向盘加热", boolText(status.climate.wheelHeat, "开启", "关闭")),
                ),
            )
        }

        FeatureSection("后排与中排座椅") {
            MetricGrid(telemetryMetrics(status, "rearSeats"))
        }

        FeatureSection(
            title = "轮胎与温度",
            subtitle = "bar 原字段与胎温；下方同时展示 kPa 原始胎压。",
        ) {
            MetricGrid(telemetryMetrics(status, "tireBar", "tireTemp"))
            DetailsCard(
                listOf(
                    DetailSpec(
                        "胎压状态",
                        when (status.tires.warning) {
                            true -> "胎压告警"
                            false -> "正常"
                            null -> "未知"
                        },
                        when (status.tires.warning) {
                            true -> ValueTone.WARN
                            false -> ValueTone.ACCENT
                            null -> ValueTone.MUTED
                        },
                    ),
                    DetailSpec("告警车轮", status.tires.warningWheel ?: "未知"),
                    DetailSpec("左前 kPa", kpaText(status.tires.fl)),
                    DetailSpec("右前 kPa", kpaText(status.tires.fr)),
                    DetailSpec("左后 kPa", kpaText(status.tires.rl)),
                    DetailSpec("右后 kPa", kpaText(status.tires.rr)),
                ),
            )
        }

        GatePanel("锁车、解锁、车窗、空调和座椅等写操作尚未启用；本页只展示云端返回的只读状态。")
    }
}

@Composable
private fun ChargingPage(status: VehicleStatus) {
    val charging = status.charging
    val scheduleText = when {
        charging.schedule == null -> "未知"
        !charging.schedule.enabled -> "未启用"
        else -> "${charging.schedule.startTime} · ${charging.schedule.repeat}"
    }
    val remainText = charging.remainMinutes?.let { minutes ->
        if (minutes >= 60) "${minutes / 60} 小时 ${minutes % 60} 分" else "$minutes 分钟"
    } ?: "未知"

    Column(verticalArrangement = Arrangement.spacedBy(18.dp)) {
        FeatureSection("电量与续航") {
            ChargeProgress(status.battery.soc)
            MetricGrid(
                listOf(
                    MetricSpec(
                        label = "纯电续航",
                        value = status.battery.rangeEvKm?.let { formatNumber(it) } ?: "--",
                        unit = "km",
                        tone = if (status.battery.rangeEvKm == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "综合续航",
                        value = status.battery.rangeTotalKm?.let { formatNumber(it) } ?: "--",
                        unit = "km",
                        tone = if (status.battery.rangeTotalKm == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "油量",
                        value = status.battery.fuelPct?.toString() ?: "--",
                        unit = "%",
                        tone = if (status.battery.fuelPct == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "电池温度",
                        value = numberText(status.battery.tempC),
                        unit = "°C",
                        tone = if (status.battery.tempC == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                ),
            )
        }

        FeatureSection(
            title = "续航口径",
            subtitle = "燃油原始续航，以及纯电 / 燃油的 CLTC、WLTC 口径。",
        ) {
            MetricGrid(telemetryMetrics(status, "range"))
        }

        FeatureSection(
            title = "充电口与交流输入",
            subtitle = "充电口状态、交流电流电压与慢充功率。",
        ) {
            MetricGrid(telemetryMetrics(status, "chargingInput"))
        }

        FeatureSection("充电状态") {
            MetricGrid(
                listOf(
                    MetricSpec(
                        label = "充电枪",
                        value = boolText(charging.plugged, "已插枪", "未插枪"),
                        tone = boolTone(charging.plugged),
                    ),
                    MetricSpec(
                        label = "充电",
                        value = boolText(charging.charging, "充电中", "未充电"),
                        tone = when (charging.charging) {
                            true -> ValueTone.ACCENT
                            false -> ValueTone.NORMAL
                            null -> ValueTone.MUTED
                        },
                    ),
                    MetricSpec(
                        label = "充电功率",
                        value = numberText(charging.powerKw),
                        unit = "kW",
                        tone = if (charging.powerKw == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "充电上限",
                        value = charging.limitPct?.toString() ?: "--",
                        unit = "%",
                        tone = if (charging.limitPct == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                ),
            )
            DetailsCard(
                listOf(
                    DetailSpec("本次充电", charging.sessionKwh?.let { "${compactNumber(it)} kWh" } ?: "未知"),
                    DetailSpec("预计剩余", remainText),
                    DetailSpec("电池预热", boolText(charging.batteryPreheat, "开启", "关闭")),
                    DetailSpec("充电预约", scheduleText),
                ),
            )
        }

        FeatureSection("电池健康") {
            MetricGrid(
                listOf(
                    MetricSpec(
                        label = "SOH",
                        value = numberText(status.battery.sohPct),
                        unit = "%",
                        tone = if (status.battery.sohPct == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "循环次数",
                        value = status.battery.cycles?.toString() ?: "--",
                        unit = "次",
                        tone = if (status.battery.cycles == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "12V 电压",
                        value = numberText(status.battery.auxVoltage12v),
                        unit = "V",
                        tone = if (status.battery.auxVoltage12v == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "充电状态",
                        value = chargingSummary(charging.charging, charging.plugged),
                        tone = when {
                            charging.charging == true -> ValueTone.ACCENT
                            charging.plugged == null && charging.charging == null -> ValueTone.MUTED
                            else -> ValueTone.NORMAL
                        },
                    ),
                ),
            )
        }

        GatePanel("充电启停、上限、预约和电池预热等写操作尚未启用；本页只展示云端返回的充电状态。")
    }
}

@Composable
private fun ReportPage(status: VehicleStatus) {
    val locked = status.doors.locked
    val windows = listOf(
        status.windows.frontLeft,
        status.windows.frontRight,
        status.windows.rearLeft,
        status.windows.rearRight,
    )
    val windowSummary = when {
        windows.any { it == null } -> "状态未知"
        windows.all { it == 0 } -> "车窗全关"
        else -> "${windows.count { it != null && it > 0 }} 扇车窗未关"
    }
    val batteryTone = when {
        status.battery.soc == null -> ValueTone.MUTED
        status.battery.soc < 20 -> ValueTone.WARN
        else -> ValueTone.NORMAL
    }
    val capabilities = status.capabilities.toSet()

    Column(verticalArrangement = Arrangement.spacedBy(18.dp)) {
        FeatureSection(
            title = "当前快照",
            subtitle = "基于本次车辆数据生成的只读体检，不包含历史行程评分。",
        ) {
            MetricGrid(
                listOf(
                    MetricSpec(
                        label = "动力电池",
                        value = status.battery.soc?.toString() ?: "--",
                        unit = "%",
                        tone = batteryTone,
                    ),
                    MetricSpec(
                        label = "纯电续航",
                        value = status.battery.rangeEvKm?.let { formatNumber(it) } ?: "--",
                        unit = "km",
                        tone = if (status.battery.rangeEvKm == null) ValueTone.MUTED else ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "胎压",
                        value = when (status.tires.warning) {
                            true -> "告警"
                            false -> "正常"
                            null -> "未知"
                        },
                        tone = when (status.tires.warning) {
                            true -> ValueTone.WARN
                            false -> ValueTone.ACCENT
                            null -> ValueTone.MUTED
                        },
                    ),
                    MetricSpec(
                        label = "门锁",
                        value = lockText(locked),
                        tone = lockTone(locked),
                    ),
                ),
            )
            DetailsCard(
                listOf(
                    DetailSpec("车窗", windowSummary),
                    DetailSpec("充电", chargingSummary(status.charging.charging, status.charging.plugged)),
                    DetailSpec("数据来源", if (status.sample) "演示数据" else "云端只读"),
                    DetailSpec("数据更新时间", relativeTime(status.updatedAt)),
                    DetailSpec("车辆数据时间", status.lastSeenAt?.let { relativeTime(it) } ?: "未提供"),
                    DetailSpec("最后上报时间", status.reportedAt?.let { relativeTime(it) } ?: "未提供"),
                    DetailSpec("累计里程", telemetryDisplay(status, "odometer") ?: "未知"),
                ),
            )
        }

        FeatureSection("平均能耗") {
            MetricGrid(telemetryMetrics(status, "efficiency"))
        }

        FeatureSection("充电后统计") {
            MetricGrid(telemetryMetrics(status, "sinceCharge"))
        }

        FeatureSection("加油后统计") {
            MetricGrid(telemetryMetrics(status, "sinceRefuel"))
        }

        FeatureSection(
            title = "能量分配",
            subtitle = "最近一段行程的能量分配占比。",
        ) {
            MetricGrid(telemetryMetrics(status, "energyBreakdown"))
        }

        FeatureSection(
            title = "数据接入进度",
            subtitle = "EXEED-Ha 的 119 个字段均有只读展示：73 个 confirmed，46 个待确认原始值。",
        ) {
            CapabilityCard(
                listOf(
                    CapabilitySpec(
                        label = "实时车况",
                        detail = "电池、门锁、空调、胎压等只读字段",
                        available = capabilities.contains("status.read"),
                    ),
                    CapabilitySpec(
                        label = "车辆定位",
                        detail = "经纬度至少一个可用时开放",
                        available = capabilities.contains("location.read"),
                    ),
                    CapabilitySpec(
                        label = "扩展车况字段",
                        detail = "73 个 confirmed 字段（72 个原始键映射 + VIN 尾号）",
                        available = status.telemetry.isNotEmpty(),
                    ),
                    CapabilitySpec(
                        label = "待确认原始字段",
                        detail = "46 个未确认字段仅展示原始值，语义与单位待验证",
                        available = status.telemetry.any { it.group.startsWith("pending") },
                    ),
                    CapabilitySpec(
                        label = "历史行程",
                        detail = "暂无历史行程接口；当前仅展示充电后、加油后统计",
                        available = false,
                    ),
                    CapabilitySpec(
                        label = "驾驶行为评分",
                        detail = "缺少事件级数据，不生成评分",
                        available = false,
                    ),
                    CapabilitySpec(
                        label = "智驾介入分析",
                        detail = "ADAS 数据需要额外协议验证",
                        available = false,
                    ),
                ),
            )
        }

        FeatureSection("历史报告") {
            EmptyPanel(
                icon = Icons.Rounded.BarChart,
                title = "历史报告尚未接入",
                message = "当前只展示本次云端快照与已采集统计。历史行程接口尚未接入，不生成周报、驾驶评分或智驾分析。",
            )
        }

        FeatureSection(
            title = "待确认·车身与热管理",
            subtitle = "仅展示云端原始值；语义与单位待确认。",
        ) {
            DetailsCard(telemetryDetails(status, "pendingBody"))
        }

        FeatureSection(
            title = "待确认·充电与电池",
            subtitle = "仅展示云端原始值；不用于充电状态判断。",
        ) {
            DetailsCard(telemetryDetails(status, "pendingCharging"))
        }

        FeatureSection(
            title = "待确认·能耗与续航",
            subtitle = "仅展示云端原始值；不替代已确认的续航与能耗字段。",
        ) {
            DetailsCard(telemetryDetails(status, "pendingEnergy"))
        }

        FeatureSection(
            title = "待确认·系统",
            subtitle = "仅展示云端原始值；语义待确认。",
        ) {
            DetailsCard(telemetryDetails(status, "pendingSystem"))
        }

        FeatureSection(
            title = "待确认·安防",
            subtitle = "仅展示云端原始值；语义待确认。",
        ) {
            DetailsCard(telemetryDetails(status, "pendingSecurity"))
        }
    }
}

@Composable
private fun KeyPage(vehicle: VehicleSummary, status: VehicleStatus) {
    val locked = status.doors.locked
    Column(verticalArrangement = Arrangement.spacedBy(18.dp)) {
        FeatureSection("车辆访问") {
            MetricGrid(
                listOf(
                    MetricSpec(
                        label = "门锁",
                        value = lockText(locked),
                        tone = lockTone(locked),
                    ),
                    MetricSpec(
                        label = "在线状态",
                        value = when (status.online) {
                            true -> "在线"
                            false -> "离线"
                            null -> "未知"
                        },
                        tone = when (status.online) {
                            true -> ValueTone.ACCENT
                            false -> ValueTone.WARN
                            null -> ValueTone.MUTED
                        },
                    ),
                    MetricSpec(
                        label = "数据更新时间",
                        value = relativeTime(status.updatedAt),
                        tone = ValueTone.NORMAL,
                    ),
                    MetricSpec(
                        label = "VIN 后六位",
                        value = vehicle.vinSuffix,
                        tone = ValueTone.NORMAL,
                    ),
                ),
            )
        }

        FeatureSection("车辆档案") {
            DetailsCard(
                listOf(
                    DetailSpec("品牌", vehicle.brand),
                    DetailSpec("车系", vehicle.series ?: "未知"),
                    DetailSpec("配置", vehicle.trim ?: "未知"),
                    DetailSpec("年款", vehicle.modelYear?.toString() ?: "未知"),
                    DetailSpec("动力类型", vehicle.powerType ?: "未知"),
                    DetailSpec("昵称", vehicle.nickname ?: "未设置"),
                    DetailSpec("账号角色", vehicle.role ?: "未知"),
                ),
            )
        }

        FeatureSection("数字钥匙") {
            EmptyPanel(
                icon = Icons.Rounded.VpnKey,
                title = "数字钥匙尚未接入",
                message = "当前云端协议 SDK 不包含 BLE / UWB 数字钥匙、临时分享和授权回收；钥匙卡与分享流程不会以模拟按钮出现。",
            )
            GatePanel("门锁写操作、数字钥匙分享和靠近解锁保持关闭。")
        }
    }
}

@Composable
private fun SecurityPage(status: VehicleStatus) {
    val location = status.location
    val latitude = location.lat
    val longitude = location.lng
    val hasCoordinates = latitude != null && longitude != null
    val security = status.security
    val capabilities = status.capabilities.toSet()
    val coordinates = if (latitude != null && longitude != null) {
        String.format(Locale.US, "%.4f, %.4f", latitude, longitude)
    } else {
        "未提供"
    }

    Column(verticalArrangement = Arrangement.spacedBy(18.dp)) {
        FeatureSection("车辆位置") {
            if (hasCoordinates) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(18.dp))
                        .background(ExeedColors.Surface)
                        .border(1.dp, ExeedColors.Line, RoundedCornerShape(18.dp))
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
                        Text(
                            text = location.address ?: "位置已上报",
                            color = ExeedColors.TextPrimary,
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.SemiBold,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                        )
                        Spacer(Modifier.height(2.dp))
                        Text(
                            text = when {
                                location.parkingSpot != null -> location.parkingSpot
                                location.updatedAt != null -> "更新于 ${relativeTime(location.updatedAt)}"
                                else -> "只读位置"
                            },
                            color = ExeedColors.TextMuted,
                            fontSize = 11.sp,
                        )
                    }
                }
                Spacer(Modifier.height(9.dp))
                DetailsCard(
                    listOf(
                        DetailSpec("坐标", coordinates),
                        DetailSpec("停车场", location.parkingSpot ?: "未知"),
                        DetailSpec("位置更新时间", location.updatedAt?.let { relativeTime(it) } ?: "未提供"),
                    ),
                )
            } else {
                EmptyPanel(
                    icon = Icons.Rounded.LocationOn,
                    title = "暂无位置数据",
                    message = "当前快照没有返回经纬度。位置字段只在云端提供坐标时显示，不会用估算位置填充。",
                )
            }
        }

        FeatureSection("安全状态") {
            MetricGrid(
                listOf(
                    MetricSpec(
                        label = "哨兵模式",
                        value = boolText(security.sentryOn, "开启", "关闭"),
                        tone = boolTone(security.sentryOn),
                    ),
                    MetricSpec(
                        label = "电子围栏",
                        value = boolText(security.geofenceEnabled, "开启", "关闭"),
                        tone = boolTone(security.geofenceEnabled),
                    ),
                    MetricSpec(
                        label = "告警",
                        value = when (security.alarmActive) {
                            true -> "告警中"
                            false -> "无告警"
                            null -> "未知"
                        },
                        tone = when (security.alarmActive) {
                            true -> ValueTone.WARN
                            false -> ValueTone.NORMAL
                            null -> ValueTone.MUTED
                        },
                    ),
                    MetricSpec(
                        label = "在线状态",
                        value = when (status.online) {
                            true -> "在线"
                            false -> "离线"
                            null -> "未知"
                        },
                        tone = when (status.online) {
                            true -> ValueTone.ACCENT
                            false -> ValueTone.WARN
                            null -> ValueTone.MUTED
                        },
                    ),
                ),
            )
            DetailsCard(
                listOf(
                    DetailSpec("哨兵灵敏度", security.sentrySensitivity?.let { "$it 级" } ?: "未知"),
                    DetailSpec("围栏半径", security.geofenceRadiusM?.let { "$it m" } ?: "未知"),
                    DetailSpec("车辆数据时间", status.lastSeenAt?.let { relativeTime(it) } ?: "未提供"),
                    DetailSpec("最后上报时间", status.reportedAt?.let { relativeTime(it) } ?: "未提供"),
                    DetailSpec("数据更新时间", relativeTime(status.updatedAt)),
                ),
            )
        }

        FeatureSection("接入进度") {
            CapabilityCard(
                listOf(
                    CapabilitySpec(
                        label = "车辆定位",
                        detail = "由 status capability 控制显示",
                        available = capabilities.contains("location.read"),
                    ),
                    CapabilitySpec(
                        label = "哨兵与围栏",
                        detail = "只读字段；当前快照未返回时显示未知",
                        available = security.sentryOn != null || security.geofenceEnabled != null,
                    ),
                    CapabilitySpec(
                        label = "告警时间线",
                        detail = "历史事件接口尚未接入",
                        available = false,
                    ),
                    CapabilitySpec(
                        label = "摄像头",
                        detail = "独立媒体通道，不纳入当前云端协议",
                        available = false,
                    ),
                ),
            )
        }

        FeatureSection("告警时间线") {
            EmptyPanel(
                icon = Icons.Rounded.Shield,
                title = "告警时间线尚未接入",
                message = "当前页面只展示现有安全字段；历史告警、哨兵事件和摄像头视频等待后续接口。",
            )
        }

        GatePanel("哨兵模式、电子围栏和告警处理等写操作保持关闭；本页不提供假开关。")
    }
}

private fun toneColor(tone: ValueTone): Color = when (tone) {
    ValueTone.NORMAL -> ExeedColors.TextPrimary
    ValueTone.MUTED -> ExeedColors.TextMuted
    ValueTone.ACCENT -> ExeedColors.Accent
    ValueTone.BLUE -> ExeedColors.AccentBlue
    ValueTone.WARN -> ExeedColors.Warn
}

private fun lockText(value: Boolean?): String = when (value) {
    true -> "已锁定"
    false -> "未锁定"
    null -> "未知"
}

private fun lockTone(value: Boolean?): ValueTone = when (value) {
    true -> ValueTone.ACCENT
    false -> ValueTone.WARN
    null -> ValueTone.MUTED
}

private fun boolText(value: Boolean?, trueText: String, falseText: String): String = when (value) {
    true -> trueText
    false -> falseText
    null -> "未知"
}

private fun boolTone(value: Boolean?): ValueTone = when (value) {
    true -> ValueTone.ACCENT
    false -> ValueTone.NORMAL
    null -> ValueTone.MUTED
}

private fun doorText(value: String?): String = when (value) {
    "closed" -> "关闭"
    "open" -> "开启"
    null -> "未知"
    else -> value
}

private fun trunkText(value: String?): String = when (value) {
    "closed" -> "已关"
    "open" -> "开启"
    null -> "未知"
    else -> value
}

private fun trunkTone(value: String?): ValueTone = when (value) {
    "closed" -> ValueTone.ACCENT
    "open" -> ValueTone.WARN
    else -> ValueTone.MUTED
}

private fun percentText(value: Int?): String = value?.let { "$it%" } ?: "未知"

private fun numberText(value: Double?): String = value?.let { compactNumber(it) } ?: "--"

private fun seatLevelText(value: Int?): String = when (value) {
    null -> "未知"
    0 -> "关闭"
    else -> "$value 档"
}

private fun kpaText(value: Double?): String =
    value?.let { "${compactNumber(it)} kPa" } ?: "未知"

private fun telemetryFields(status: VehicleStatus, vararg groups: String): List<TelemetryField> =
    status.telemetry.filter { it.group in groups }

private fun telemetryMetrics(status: VehicleStatus, vararg groups: String): List<MetricSpec> =
    telemetryFields(status, *groups).map { field ->
        MetricSpec(
            label = field.label,
            value = field.value ?: if (field.unit.isBlank()) "未知" else "--",
            unit = field.unit.takeIf { it.isNotBlank() },
            tone = if (field.value == null) ValueTone.MUTED else ValueTone.NORMAL,
        )
    }

private fun telemetryDisplay(status: VehicleStatus, key: String): String? {
    val field = status.telemetry.firstOrNull { it.key == key } ?: return null
    val value = field.value ?: return if (field.unit.isBlank()) "未知" else "--"
    return if (field.unit.isBlank()) value else "$value ${field.unit}"
}

private fun telemetryDetails(status: VehicleStatus, vararg groups: String): List<DetailSpec> =
    telemetryFields(status, *groups).map { field ->
        val value = field.value ?: if (field.unit.isBlank()) "未知" else "--"
        val display = if (field.unit.isBlank()) value else "$value ${field.unit}"
        DetailSpec(
            label = field.label,
            value = display,
            tone = if (field.value == null) ValueTone.MUTED else ValueTone.NORMAL,
        )
    }

private fun chargingSummary(charging: Boolean?, plugged: Boolean?): String = when {
    charging == true -> "充电中"
    plugged == true -> "已插枪 · 未充电"
    plugged == false -> "未插枪"
    charging == false -> "未充电"
    else -> "状态未知"
}
