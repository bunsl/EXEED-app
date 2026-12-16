package com.example.exeed.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.Close
import androidx.compose.material.icons.rounded.Lock
import androidx.compose.material.icons.rounded.Visibility
import androidx.compose.material.icons.rounded.VisibilityOff
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.OutlinedTextFieldDefaults
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.exeed.data.DataSourceMode
import com.example.exeed.protocol.TokenTools
import com.example.exeed.ui.theme.AppThemeMode
import com.example.exeed.ui.theme.ExeedColors
import com.example.exeed.util.formatEpochSeconds
import java.time.Instant

@Composable
fun SessionSheet(
    savedToken: String?,
    mode: DataSourceMode,
    protocolConfigured: Boolean,
    autoRefresh: Boolean,
    themeMode: AppThemeMode,
    onSelectMode: (DataSourceMode) -> Unit,
    onToggleAutoRefresh: (Boolean) -> Unit,
    onSelectTheme: (AppThemeMode) -> Unit,
    onSave: (String) -> Unit,
    onClear: () -> Unit,
    onDismiss: () -> Unit,
) {
    BackHandler(onBack = onDismiss)

    var input by remember { mutableStateOf("") }
    var masked by remember { mutableStateOf(true) }
    var message by remember { mutableStateOf<String?>(null) }
    var isError by remember { mutableStateOf(false) }
    val savedExpiry = savedToken
        ?.let { TokenTools.jwtExpiryEpochSeconds(it) }
        ?.let { formatEpochSeconds(it) }
    val cloudAvailable = savedToken != null && protocolConfigured

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.64f))
            .clickable(onClick = onDismiss),
    ) {
        Column(
            modifier = Modifier
                .align(Alignment.BottomCenter)
                .fillMaxWidth()
                .clip(RoundedCornerShape(topStart = 26.dp, topEnd = 26.dp))
                .background(ExeedColors.SurfaceLow)
                .clickable(
                    interactionSource = remember { MutableInteractionSource() },
                    indication = null,
                    onClick = {},
                )
                .navigationBarsPadding()
                .imePadding()
                .padding(horizontal = 18.dp, vertical = 14.dp),
        ) {
            Box(
                modifier = Modifier
                    .align(Alignment.CenterHorizontally)
                    .size(width = 38.dp, height = 4.dp)
                    .clip(RoundedCornerShape(50))
                    .background(ExeedColors.LineStrong),
            )
            Spacer(Modifier.size(14.dp))

            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text(
                        text = "CREDENTIALS",
                        color = ExeedColors.TextMuted,
                        fontSize = 10.sp,
                        fontWeight = FontWeight.SemiBold,
                        letterSpacing = 1.1.sp,
                    )
                    Text(
                        text = "连接与外观",
                        color = ExeedColors.TextPrimary,
                        fontSize = 22.sp,
                        fontWeight = FontWeight.Bold,
                    )
                }
                Box(
                    modifier = Modifier
                        .size(38.dp)
                        .clip(RoundedCornerShape(13.dp))
                        .background(ExeedColors.Surface)
                        .border(1.dp, ExeedColors.Line, RoundedCornerShape(13.dp))
                        .clickable(onClick = onDismiss),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Close,
                        contentDescription = "关闭",
                        tint = ExeedColors.TextMuted,
                        modifier = Modifier.size(18.dp),
                    )
                }
            }
            Spacer(Modifier.size(10.dp))
            Text(
                text = "eApp token 只保存在本机系统安全存储中。保存后可在下方选择演示数据或云端只读；云端模式只读取车况，不启用写操作。",
                color = ExeedColors.TextMuted,
                fontSize = 12.sp,
                lineHeight = 19.sp,
            )
            Spacer(Modifier.size(14.dp))

            Column(
                modifier = Modifier.verticalScroll(rememberScrollState()),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(ExeedColors.Surface)
                        .border(1.dp, ExeedColors.Line, RoundedCornerShape(16.dp))
                        .padding(13.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Box(
                        modifier = Modifier
                            .size(34.dp)
                            .clip(RoundedCornerShape(11.dp))
                            .background(ExeedColors.AccentSoft),
                        contentAlignment = Alignment.Center,
                    ) {
                        Icon(
                            imageVector = Icons.Rounded.Lock,
                            contentDescription = null,
                            tint = ExeedColors.Accent,
                            modifier = Modifier.size(18.dp),
                        )
                    }
                    Spacer(Modifier.width(10.dp))
                    Column(Modifier.weight(1f)) {
                        Text(
                            text = if (savedToken != null) {
                                "已保存到系统安全存储"
                            } else {
                                "尚未保存 eApp token"
                            },
                            color = ExeedColors.TextPrimary,
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.SemiBold,
                        )
                        Text(
                            text = when {
                                savedToken == null -> "需要导入后才能连接云端"
                                savedExpiry != null -> "token 到期时间约 $savedExpiry"
                                else -> "已保存 token，到期时间未识别"
                            },
                            color = ExeedColors.TextMuted,
                            fontSize = 11.sp,
                            lineHeight = 15.sp,
                        )
                    }
                    if (savedToken != null) {
                        Text(
                            text = "清除",
                            color = ExeedColors.Warn,
                            fontSize = 11.5.sp,
                            fontWeight = FontWeight.Medium,
                            modifier = Modifier
                                .clip(RoundedCornerShape(8.dp))
                                .clickable {
                                    onClear()
                                    message = "已清除本机保存的 token"
                                    isError = false
                                }
                                .padding(horizontal = 6.dp, vertical = 6.dp),
                        )
                    }
                }

                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(ExeedColors.Surface)
                        .border(1.dp, ExeedColors.Line, RoundedCornerShape(16.dp))
                        .padding(13.dp),
                    verticalArrangement = Arrangement.spacedBy(9.dp),
                ) {
                    Row(verticalAlignment = Alignment.CenterVertically) {
                        Text(
                            text = "数据源",
                            color = ExeedColors.TextPrimary,
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.SemiBold,
                            modifier = Modifier.weight(1f),
                        )
                        Text(
                            text = if (protocolConfigured) "协议参数已配置" else "协议参数未配置",
                            color = if (protocolConfigured) ExeedColors.Accent else ExeedColors.Warn,
                            fontSize = 10.5.sp,
                        )
                    }
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        DataSourceOption(
                            label = "演示数据",
                            selected = mode == DataSourceMode.DEMO,
                            enabled = true,
                            modifier = Modifier.weight(1f),
                        ) {
                            onSelectMode(DataSourceMode.DEMO)
                            message = "已切换到演示数据"
                            isError = false
                        }
                        DataSourceOption(
                            label = "云端只读",
                            selected = mode == DataSourceMode.CLOUD,
                            enabled = cloudAvailable,
                            modifier = Modifier.weight(1f),
                        ) {
                            onSelectMode(DataSourceMode.CLOUD)
                            message = "正在切换到云端只读数据"
                            isError = false
                        }
                    }
                    Text(
                        text = when {
                            !protocolConfigured -> "云端只读需要 app 级协议参数；当前构建未配置。"
                            savedToken == null -> "保存有效 eApp token 后即可切换到云端只读。"
                            else -> "云端只读只读取车况；写操作保持关闭。"
                        },
                        color = ExeedColors.TextMuted,
                        fontSize = 10.5.sp,
                        lineHeight = 15.sp,
                    )
                }

                Column(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(ExeedColors.Surface)
                        .border(1.dp, ExeedColors.Line, RoundedCornerShape(16.dp))
                        .padding(13.dp),
                    verticalArrangement = Arrangement.spacedBy(9.dp),
                ) {
                    Text(
                        text = "外观",
                        color = ExeedColors.TextPrimary,
                        fontSize = 12.5.sp,
                        fontWeight = FontWeight.SemiBold,
                    )
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                        DataSourceOption(
                            label = AppThemeMode.DARK.label,
                            selected = themeMode == AppThemeMode.DARK,
                            enabled = true,
                            modifier = Modifier.weight(1f),
                        ) {
                            onSelectTheme(AppThemeMode.DARK)
                        }
                        DataSourceOption(
                            label = AppThemeMode.LIGHT.label,
                            selected = themeMode == AppThemeMode.LIGHT,
                            enabled = true,
                            modifier = Modifier.weight(1f),
                        ) {
                            onSelectTheme(AppThemeMode.LIGHT)
                        }
                        DataSourceOption(
                            label = AppThemeMode.AUTO.label,
                            selected = themeMode == AppThemeMode.AUTO,
                            enabled = true,
                            modifier = Modifier.weight(1f),
                        ) {
                            onSelectTheme(AppThemeMode.AUTO)
                        }
                    }
                    Text(
                        text = "自动模式白天 06:00–18:00 使用浅色，其余时间使用深色；强调色随电量在青、蓝、琥珀之间切换。",
                        color = ExeedColors.TextMuted,
                        fontSize = 10.5.sp,
                        lineHeight = 15.sp,
                    )
                }

                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .clip(RoundedCornerShape(16.dp))
                        .background(ExeedColors.Surface)
                        .border(1.dp, ExeedColors.Line, RoundedCornerShape(16.dp))
                        .padding(horizontal = 13.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f)) {
                        Text(
                            text = "自动刷新",
                            color = ExeedColors.TextPrimary,
                            fontSize = 12.5.sp,
                            fontWeight = FontWeight.SemiBold,
                        )
                        Text(
                            text = "云端只读模式下每 60 秒刷新一次",
                            color = ExeedColors.TextMuted,
                            fontSize = 10.5.sp,
                            lineHeight = 15.sp,
                        )
                    }
                    Switch(
                        checked = autoRefresh,
                        onCheckedChange = onToggleAutoRefresh,
                        colors = SwitchDefaults.colors(
                            checkedThumbColor = ExeedColors.OnAccent,
                            checkedTrackColor = ExeedColors.Accent,
                            checkedBorderColor = ExeedColors.Accent,
                            uncheckedThumbColor = ExeedColors.TextMuted,
                            uncheckedTrackColor = ExeedColors.SurfaceHigh,
                            uncheckedBorderColor = ExeedColors.LineStrong,
                        ),
                    )
                }

                OutlinedTextField(
                    value = input,
                    onValueChange = {
                        input = it
                        message = null
                    },
                    modifier = Modifier.fillMaxWidth(),
                    placeholder = {
                        Text(
                            text = "粘贴 eApp token（eyJ...）",
                            color = ExeedColors.TextFaint,
                            fontSize = 12.sp,
                        )
                    },
                    textStyle = TextStyle(
                        color = ExeedColors.TextPrimary,
                        fontSize = 12.sp,
                        lineHeight = 18.sp,
                        fontFamily = FontFamily.Monospace,
                    ),
                    minLines = 3,
                    maxLines = 5,
                    visualTransformation = if (masked) {
                        PasswordVisualTransformation()
                    } else {
                        VisualTransformation.None
                    },
                    trailingIcon = {
                        IconButton(onClick = { masked = !masked }) {
                            Icon(
                                imageVector = if (masked) {
                                    Icons.Rounded.Visibility
                                } else {
                                    Icons.Rounded.VisibilityOff
                                },
                                contentDescription = if (masked) "显示 token" else "隐藏 token",
                                tint = ExeedColors.TextMuted,
                            )
                        }
                    },
                    shape = RoundedCornerShape(14.dp),
                    colors = OutlinedTextFieldDefaults.colors(
                        focusedTextColor = ExeedColors.TextPrimary,
                        unfocusedTextColor = ExeedColors.TextPrimary,
                        cursorColor = ExeedColors.Accent,
                        focusedBorderColor = ExeedColors.Accent.copy(alpha = 0.6f),
                        unfocusedBorderColor = ExeedColors.LineStrong,
                        focusedContainerColor = ExeedColors.Surface,
                        unfocusedContainerColor = ExeedColors.Surface,
                        focusedPlaceholderColor = ExeedColors.TextFaint,
                        unfocusedPlaceholderColor = ExeedColors.TextFaint,
                    ),
                )

                message?.let { currentMessage ->
                    Text(
                        text = currentMessage,
                        color = if (isError) ExeedColors.Warn else ExeedColors.Accent,
                        fontSize = 11.5.sp,
                        lineHeight = 16.sp,
                    )
                }

                Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                    SheetButton(
                        text = "安全保存",
                        primary = true,
                        modifier = Modifier.weight(1f),
                    ) {
                        val normalized = TokenTools.normalizeToken(input)
                        val expiry = TokenTools.jwtExpiryEpochSeconds(normalized)
                        when {
                            normalized.isEmpty() -> {
                                message = "请先粘贴 eApp token"
                                isError = true
                            }

                            normalized.split(".").size < 3 || expiry == null -> {
                                message = "未识别到完整 JWT 或 exp，请检查 token"
                                isError = true
                            }

                            expiry <= Instant.now().epochSecond -> {
                                message = "token 已过期，请重新从星途 App 获取"
                                isError = true
                            }

                            else -> {
                                onSave(normalized)
                                input = ""
                                masked = true
                                message = "已保存到系统安全存储"
                                isError = false
                            }
                        }
                    }
                    SheetButton(
                        text = "关闭",
                        primary = false,
                        modifier = Modifier.weight(1f),
                        onClick = onDismiss,
                    )
                }

                Text(
                    text = "只读阶段不会展示或记录完整 token。明文仅用于本地校验与换取 sdk_token；未配置协议参数时不会发起云端请求。",
                    color = ExeedColors.TextFaint,
                    fontSize = 10.5.sp,
                    lineHeight = 16.sp,
                )
            }
            Spacer(Modifier.size(4.dp))
        }
    }
}

@Composable
private fun DataSourceOption(
    label: String,
    selected: Boolean,
    enabled: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val shape = RoundedCornerShape(12.dp)
    Box(
        modifier = modifier
            .clip(shape)
            .background(if (selected) ExeedColors.AccentSoft else ExeedColors.Surface)
            .border(
                width = 1.dp,
                color = if (selected) ExeedColors.Accent.copy(alpha = 0.55f) else ExeedColors.LineStrong,
                shape = shape,
            )
            .clickable(enabled = enabled, onClick = onClick)
            .padding(vertical = 10.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = label,
            color = when {
                !enabled -> ExeedColors.TextFaint
                selected -> ExeedColors.Accent
                else -> ExeedColors.TextPrimary
            },
            fontSize = 11.5.sp,
            fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Medium,
        )
    }
}

@Composable
private fun SheetButton(
    text: String,
    primary: Boolean,
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
) {
    val shape = RoundedCornerShape(14.dp)
    Box(
        modifier = modifier
            .clip(shape)
            .background(if (primary) ExeedColors.Accent else ExeedColors.Surface)
            .border(1.dp, if (primary) Color.Transparent else ExeedColors.LineStrong, shape)
            .clickable(onClick = onClick)
            .padding(vertical = 13.dp),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = text,
            color = if (primary) ExeedColors.OnAccent else ExeedColors.TextPrimary,
            fontSize = 12.5.sp,
            fontWeight = FontWeight.SemiBold,
        )
    }
}
