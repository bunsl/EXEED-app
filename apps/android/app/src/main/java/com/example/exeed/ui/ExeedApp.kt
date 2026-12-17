package com.example.exeed.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.rounded.BarChart
import androidx.compose.material.icons.rounded.Bolt
import androidx.compose.material.icons.rounded.DirectionsCar
import androidx.compose.material.icons.rounded.Home
import androidx.compose.material.icons.rounded.Refresh
import androidx.compose.material.icons.rounded.Settings
import androidx.compose.material.icons.rounded.Shield
import androidx.compose.material.icons.rounded.VpnKey
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.exeed.data.DataSourceMode
import com.example.exeed.data.DataSourcePreferences
import com.example.exeed.data.ExeedCloudVehicleProvider
import com.example.exeed.data.MockVehicleProvider
import com.example.exeed.model.VehicleStatus
import com.example.exeed.model.VehicleSummary
import com.example.exeed.protocol.ExeedCloudClient
import com.example.exeed.protocol.ProtocolConfigs
import com.example.exeed.protocol.ProtocolErrorKind
import com.example.exeed.protocol.ProtocolException
import com.example.exeed.protocol.UrlConnectionProtocolTransport
import com.example.exeed.security.AndroidTokenStore
import com.example.exeed.ui.theme.AppThemeMode
import com.example.exeed.ui.theme.ExeedColors
import com.example.exeed.ui.theme.ExeedThemeState
import com.example.exeed.util.relativeTime
import java.io.IOException
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.delay

data class NavTab(
    val label: String,
    val icon: ImageVector,
)

data class FeatureTab(
    val eyebrow: String,
    val title: String,
    val phase: String,
    val description: String,
)

private val navTabs = listOf(
    NavTab("首页", Icons.Rounded.Home),
    NavTab("控车", Icons.Rounded.DirectionsCar),
    NavTab("充电", Icons.Rounded.Bolt),
    NavTab("报告", Icons.Rounded.BarChart),
    NavTab("钥匙", Icons.Rounded.VpnKey),
    NavTab("安防", Icons.Rounded.Shield),
)

private val featureTabs = listOf(
    FeatureTab(
        eyebrow = "VEHICLE STATUS",
        title = "控车",
        phase = "只读",
        description = "查看门锁、车窗、空调与胎压的当前状态。锁车、解锁、温控等写操作等待协议与车型能力验证。",
    ),
    FeatureTab(
        eyebrow = "CHARGING & ENERGY",
        title = "充电",
        phase = "只读",
        description = "当前电量、续航、油量与充电状态。充电启停、上限和预约保持关闭；未返回的字段显示为未知。",
    ),
    FeatureTab(
        eyebrow = "DRIVING SNAPSHOT",
        title = "报告",
        phase = "快照",
        description = "基于当前云端快照的车辆体检。历史行程、驾驶行为与智驾报告尚未接入，不生成模拟评分。",
    ),
    FeatureTab(
        eyebrow = "VEHICLE ACCESS",
        title = "钥匙",
        phase = "只读",
        description = "当前车辆访问状态与车辆档案。数字钥匙、蓝牙 / UWB 控车和临时分享尚未纳入当前协议。",
    ),
    FeatureTab(
        eyebrow = "SECURITY & LOCATION",
        title = "安防",
        phase = "只读",
        description = "当前车辆位置与安全状态。哨兵、电子围栏、告警时间线和摄像头等待接口验证。",
    ),
)

@Composable
fun ExeedApp() {
    val context = LocalContext.current
    val tokenStore = remember { AndroidTokenStore(context) }
    val dataSourcePreferences = remember { DataSourcePreferences(context) }
    val protocolConfig = remember { ProtocolConfigs.fromBuildConfig() }
    val protocolConfigured = remember { ProtocolConfigs.isConfigured(protocolConfig) }
    var autoRefresh by remember { mutableStateOf(dataSourcePreferences.autoRefresh) }
    var themeMode by remember {
        mutableStateOf(AppThemeMode.fromStorage(dataSourcePreferences.themeMode))
    }
    var savedToken by remember { mutableStateOf(tokenStore.loadToken()) }
    var mode by remember {
        mutableStateOf(
            if (dataSourcePreferences.mode == DataSourceMode.CLOUD &&
                savedToken != null &&
                protocolConfigured
            ) {
                DataSourceMode.CLOUD
            } else {
                DataSourceMode.DEMO
            },
        )
    }
    var selectedTab by rememberSaveable { mutableIntStateOf(0) }
    var showSessionSheet by rememberSaveable { mutableStateOf(false) }
    var cloudContent by remember { mutableStateOf<Pair<VehicleSummary, VehicleStatus>?>(null) }
    var cloudLoading by remember { mutableStateOf(false) }
    var cloudError by remember { mutableStateOf<String?>(null) }
    var refreshNonce by remember { mutableIntStateOf(0) }
    val demoContent = remember {
        val provider = MockVehicleProvider()
        val vehicle = provider.listVehicles().first()
        vehicle to provider.getStatus(vehicle.id)
    }

    LaunchedEffect(mode, savedToken, protocolConfigured, refreshNonce) {
        if (mode != DataSourceMode.CLOUD) {
            cloudContent = null
            cloudLoading = false
            cloudError = null
            return@LaunchedEffect
        }

        val token = savedToken
        if (token == null || !protocolConfigured) {
            mode = DataSourceMode.DEMO
            dataSourcePreferences.mode = DataSourceMode.DEMO
            cloudContent = null
            cloudLoading = false
            cloudError = null
            return@LaunchedEffect
        }

        cloudLoading = true
        cloudError = null
        cloudContent = null
        try {
            val provider = ExeedCloudVehicleProvider(
                eappToken = token,
                client = ExeedCloudClient(protocolConfig, UrlConnectionProtocolTransport()),
            )
            val vehicles = provider.listVehicles()
            val first = vehicles.firstOrNull() ?: throw IllegalArgumentException("No vehicles")
            cloudContent = first to provider.getStatus(first.id)
        } catch (error: CancellationException) {
            throw error
        } catch (error: Exception) {
            cloudError = cloudErrorMessage(error)
        } finally {
            cloudLoading = false
        }
    }

    LaunchedEffect(mode, autoRefresh) {
        if (mode == DataSourceMode.CLOUD && autoRefresh) {
            while (true) {
                delay(60_000)
                refreshNonce++
            }
        }
    }

    val activeContent = if (mode == DataSourceMode.DEMO) demoContent else cloudContent

    LaunchedEffect(themeMode) {
        ExeedThemeState.mode = themeMode
    }
    LaunchedEffect(activeContent?.second?.battery?.soc) {
        ExeedThemeState.batterySoc = activeContent?.second?.battery?.soc
    }
    LaunchedEffect(Unit) {
        while (true) {
            delay(60_000)
            ExeedThemeState.refreshMinute()
        }
    }

    Box(Modifier.fillMaxSize()) {
        if (activeContent != null) {
            ExeedMainScaffold(
                vehicle = activeContent.first,
                status = activeContent.second,
                selectedTab = selectedTab,
                onSelectTab = { selectedTab = it },
                onOpenSettings = { showSessionSheet = true },
                onRefresh = if (mode == DataSourceMode.CLOUD) {
                    { refreshNonce++ }
                } else {
                    null
                },
            )
        } else {
            CloudStateScreen(
                loading = cloudLoading,
                message = cloudError,
                onRetry = { refreshNonce++ },
                onOpenSettings = { showSessionSheet = true },
                onUseDemo = {
                    mode = DataSourceMode.DEMO
                    dataSourcePreferences.mode = DataSourceMode.DEMO
                },
            )
        }

        if (showSessionSheet) {
            SessionSheet(
                savedToken = savedToken,
                mode = mode,
                protocolConfigured = protocolConfigured,
                autoRefresh = autoRefresh,
                themeMode = themeMode,
                onSelectMode = { nextMode ->
                    if (nextMode == DataSourceMode.CLOUD) {
                        if (savedToken != null && protocolConfigured) {
                            mode = DataSourceMode.CLOUD
                            dataSourcePreferences.mode = DataSourceMode.CLOUD
                        }
                    } else {
                        mode = DataSourceMode.DEMO
                        dataSourcePreferences.mode = DataSourceMode.DEMO
                    }
                },
                onToggleAutoRefresh = { enabled ->
                    autoRefresh = enabled
                    dataSourcePreferences.autoRefresh = enabled
                },
                onSelectTheme = { nextMode ->
                    themeMode = nextMode
                    dataSourcePreferences.themeMode = nextMode.storageValue
                },
                onSave = { token ->
                    tokenStore.saveToken(token)
                    savedToken = token
                },
                onClear = {
                    tokenStore.clearToken()
                    savedToken = null
                    if (mode == DataSourceMode.CLOUD) {
                        mode = DataSourceMode.DEMO
                        dataSourcePreferences.mode = DataSourceMode.DEMO
                    }
                },
                onDismiss = { showSessionSheet = false },
            )
        }
    }
}

@Composable
private fun ExeedMainScaffold(
    vehicle: VehicleSummary,
    status: VehicleStatus,
    selectedTab: Int,
    onSelectTab: (Int) -> Unit,
    onOpenSettings: () -> Unit,
    onRefresh: (() -> Unit)?,
) {
    Scaffold(
        containerColor = ExeedColors.Background,
        contentWindowInsets = WindowInsets(0, 0, 0, 0),
        topBar = {
            ExeedTopBar(
                vehicle = vehicle,
                status = status,
                onOpenSettings = onOpenSettings,
                onRefresh = onRefresh,
            )
        },
        bottomBar = {
            ExeedBottomBar(
                selectedTab = selectedTab,
                onSelect = onSelectTab,
            )
        },
    ) { innerPadding ->
        Box(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding),
        ) {
            if (selectedTab == 0) {
                HomeScreen(
                    status = status,
                    onOpenControl = { onSelectTab(1) },
                )
            } else {
                FeatureScreen(
                    tab = navTabs[selectedTab],
                    feature = featureTabs[selectedTab - 1],
                    vehicle = vehicle,
                    status = status,
                )
            }
        }
    }
}

@Composable
private fun CloudStateScreen(
    loading: Boolean,
    message: String?,
    onRetry: () -> Unit,
    onOpenSettings: () -> Unit,
    onUseDemo: () -> Unit,
) {
    val isLoading = loading || message == null
    Column(
        modifier = Modifier
            .fillMaxSize()
            .background(ExeedColors.Background)
            .statusBarsPadding()
            .navigationBarsPadding()
            .padding(horizontal = 28.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center,
    ) {
        BrandMark()
        Spacer(Modifier.height(18.dp))
        Text(
            text = if (isLoading) "正在读取云端车况" else "云端只读数据未加载",
            color = ExeedColors.TextPrimary,
            fontSize = 20.sp,
            fontWeight = FontWeight.Bold,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(8.dp))
        Text(
            text = if (isLoading) "正在获取车辆列表与最新状态…" else (message ?: "请稍后重试"),
            color = ExeedColors.TextMuted,
            fontSize = 12.5.sp,
            lineHeight = 19.sp,
            textAlign = TextAlign.Center,
        )
        Spacer(Modifier.height(22.dp))
        if (isLoading) {
            CircularProgressIndicator(
                color = ExeedColors.Accent,
                strokeWidth = 2.dp,
                modifier = Modifier.size(28.dp),
            )
        } else {
            StateActionButton(text = "重试", primary = true, onClick = onRetry)
            Spacer(Modifier.height(10.dp))
            StateActionButton(text = "打开凭据设置", primary = false, onClick = onOpenSettings)
            Spacer(Modifier.height(10.dp))
            StateActionButton(text = "使用演示数据", primary = false, onClick = onUseDemo)
        }
    }
}

@Composable
private fun StateActionButton(
    text: String,
    primary: Boolean,
    onClick: () -> Unit,
) {
    val shape = RoundedCornerShape(14.dp)
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .clip(shape)
            .background(if (primary) ExeedColors.Accent else ExeedColors.Surface)
            .border(
                width = 1.dp,
                color = if (primary) Color.Transparent else ExeedColors.LineStrong,
                shape = shape,
            )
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

private fun cloudErrorMessage(error: Throwable): String {
    return when (error) {
        is ProtocolException -> when (error.kind) {
            ProtocolErrorKind.AUTH -> "eApp token 已失效，请在凭据设置中重新导入。"
            ProtocolErrorKind.CONFIGURATION -> "协议参数未配置。"
            else -> "云端服务返回异常，请稍后重试。"
        }

        is IOException -> "网络连接失败，请检查网络后重试。"
        is IllegalArgumentException -> "账号下没有可用车辆。"
        else -> "读取云端车况失败，请稍后重试。"
    }
}

@Composable
private fun ExeedTopBar(
    vehicle: VehicleSummary,
    status: VehicleStatus,
    onOpenSettings: () -> Unit,
    onRefresh: (() -> Unit)? = null,
) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .background(ExeedColors.Background)
            .statusBarsPadding(),
    ) {
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 16.dp, vertical = 12.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            BrandMark()
            Spacer(Modifier.width(11.dp))
            Column(Modifier.weight(1f)) {
                Text(
                    text = vehicle.series ?: "EXEED 车辆",
                    color = ExeedColors.TextPrimary,
                    fontSize = 16.sp,
                    fontWeight = FontWeight.SemiBold,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                )
                Row(verticalAlignment = Alignment.CenterVertically) {
                    Box(
                        modifier = Modifier
                            .size(6.dp)
                            .clip(CircleShape)
                            .background(
                                if (status.online == true) ExeedColors.Accent else ExeedColors.TextFaint,
                            ),
                    )
                    Spacer(Modifier.width(6.dp))
                    Text(
                        text = buildString {
                            append(
                                when (status.online) {
                                    true -> "在线"
                                    false -> "离线"
                                    null -> "状态未知"
                                },
                            )
                            append(" · ")
                            val lastSeenAt = status.lastSeenAt
                            append(if (lastSeenAt == null) "数据时间未知" else "车辆数据 ${relativeTime(lastSeenAt)}")
                        },
                        color = ExeedColors.TextMuted,
                        fontSize = 11.5.sp,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f, fill = false),
                    )
                    if (status.sample) {
                        Spacer(Modifier.width(6.dp))
                        MiniTag("演示")
                    }
                }
            }
            Spacer(Modifier.width(8.dp))
            if (onRefresh != null) {
                Box(
                    modifier = Modifier
                        .size(38.dp)
                        .clip(RoundedCornerShape(13.dp))
                        .background(ExeedColors.Surface)
                        .border(1.dp, ExeedColors.Line, RoundedCornerShape(13.dp))
                        .clickable(onClick = onRefresh),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        imageVector = Icons.Rounded.Refresh,
                        contentDescription = "刷新云端车况",
                        tint = ExeedColors.TextMuted,
                        modifier = Modifier.size(19.dp),
                    )
                }
                Spacer(Modifier.width(8.dp))
            }
            Box(
                modifier = Modifier
                    .size(38.dp)
                    .clip(RoundedCornerShape(13.dp))
                    .background(ExeedColors.Surface)
                    .border(1.dp, ExeedColors.Line, RoundedCornerShape(13.dp))
                    .clickable(onClick = onOpenSettings),
                contentAlignment = Alignment.Center,
            ) {
                Icon(
                    imageVector = Icons.Rounded.Settings,
                    contentDescription = "打开凭据设置",
                    tint = ExeedColors.TextMuted,
                    modifier = Modifier.size(19.dp),
                )
            }
        }
        HorizontalDivider(color = ExeedColors.Line)
    }
}

@Composable
private fun BrandMark() {
    Box(
        modifier = Modifier
            .size(38.dp)
            .clip(RoundedCornerShape(13.dp))
            .background(ExeedColors.Surface)
            .border(
                width = 1.dp,
                color = ExeedColors.Accent.copy(alpha = 0.32f),
                shape = RoundedCornerShape(13.dp),
            ),
        contentAlignment = Alignment.Center,
    ) {
        Text(
            text = "E",
            color = ExeedColors.Accent,
            fontSize = 20.sp,
            fontWeight = FontWeight.ExtraBold,
            fontFamily = FontFamily.Monospace,
        )
    }
}

@Composable
private fun MiniTag(text: String) {
    val shape = RoundedCornerShape(50)
    Text(
        text = text,
        modifier = Modifier
            .border(1.dp, ExeedColors.LineStrong, shape)
            .padding(horizontal = 6.dp, vertical = 1.dp),
        color = ExeedColors.TextMuted,
        fontSize = 9.5.sp,
        lineHeight = 12.sp,
        maxLines = 1,
    )
}

@Composable
private fun ExeedBottomBar(selectedTab: Int, onSelect: (Int) -> Unit) {
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .background(ExeedColors.Background)
            .navigationBarsPadding(),
    ) {
        HorizontalDivider(color = ExeedColors.Line)
        Row(
            modifier = Modifier
                .fillMaxWidth()
                .padding(horizontal = 9.dp, vertical = 8.dp)
                .clip(RoundedCornerShape(22.dp))
                .background(ExeedColors.Surface)
                .border(1.dp, ExeedColors.LineStrong, RoundedCornerShape(22.dp))
                .padding(4.dp),
        ) {
            navTabs.forEachIndexed { index, tab ->
                val selected = index == selectedTab
                Column(
                    modifier = Modifier
                        .weight(1f)
                        .clip(RoundedCornerShape(16.dp))
                        .background(
                            if (selected) ExeedColors.AccentSoft else Color.Transparent,
                        )
                        .selectable(
                            selected = selected,
                            role = Role.Tab,
                            onClick = { onSelect(index) },
                        )
                        .padding(vertical = 7.dp),
                    horizontalAlignment = Alignment.CenterHorizontally,
                ) {
                    Icon(
                        imageVector = tab.icon,
                        contentDescription = tab.label,
                        tint = if (selected) ExeedColors.Accent else ExeedColors.TextFaint,
                        modifier = Modifier.size(20.dp),
                    )
                    Spacer(Modifier.size(3.dp))
                    Text(
                        text = tab.label,
                        color = if (selected) ExeedColors.Accent else ExeedColors.TextFaint,
                        fontSize = 10.sp,
                        fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
                        maxLines = 1,
                    )
                }
            }
        }
    }
}
