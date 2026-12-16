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
    val items: List<String>,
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
        eyebrow = "REMOTE CONTROL",
        title = "控车",
        phase = "v0.3",
        description = "门锁、车窗、空调等写操作在第一阶段保持关闭，等待协议与车型能力逐项验证。写操作启用后统一采用异步回执、幂等请求键和失败不自动重发机制。",
        items = listOf(
            "门锁与车窗：优先验证锁车、解锁和车窗状态，参数范围以车端回执为准。",
            "空调与座椅：温度、风量和座椅档位需确认车型能力，不猜测默认参数。",
            "场景编排：只组合已验证动作；批量执行逐条记录，避免竞态和重复下发。",
            "执行回执：区分受理、执行中、成功、失败与结果未知，并保留原请求标识。",
        ),
    ),
    FeatureTab(
        eyebrow = "CHARGING & ENERGY",
        title = "充电",
        phase = "v0.2 – v0.4",
        description = "先展示云端可读取的 SOC、续航、充电枪与充电状态，再逐步接入可控项和统计。未在真实接口中出现的数据不用估算值填充。",
        items = listOf(
            "状态读取：SOC、纯电 / 综合续航、油量、充电枪和充电状态。",
            "充电控制：启停、上限与预约必须先完成协议和车型验证。",
            "能耗与行程：仅在云端提供可用数据时展示。",
            "电池健康：SOH、循环次数等字段只在接口稳定返回后展示。",
        ),
    ),
    FeatureTab(
        eyebrow = "DRIVING INSIGHTS",
        title = "报告",
        phase = "v0.4+",
        description = "驾驶周报、智驾介入和路线能耗依赖云端历史数据。当前版本不提供模拟评分，也不把演示数字包装成真实报告。",
        items = listOf(
            "行程与能耗：接入真实行程接口后再生成周报和趋势。",
            "驾驶行为：仅在具备事件级数据时计算，不伪造评分。",
            "智驾介入：ADAS 数据需要额外协议验证，排在基础能力之后。",
            "分享长图：先确认数据来源可信，再实现客户端导出。",
        ),
    ),
    FeatureTab(
        eyebrow = "DIGITAL KEY",
        title = "钥匙",
        phase = "另行立项",
        description = "BLE / UWB 数字钥匙不属于当前云端协议 SDK 的范围，需要单独立项并完成安全评审。原型里的钥匙卡和分享流程不直接等同于可用的数字钥匙。",
        items = listOf(
            "云端授权记录：如果云端提供钥匙授权列表，可以先做只读展示。",
            "临时钥匙分享：依赖车厂授权接口和安全设计，当前不纳入实现。",
            "蓝牙 / UWB 控车：参考 SDK 明确不包含蓝牙钥匙实现。",
            "安全边界：近场认证、钥匙签发与权限回收独立评估后再进入路线图。",
        ),
    ),
    FeatureTab(
        eyebrow = "SECURITY & LOCATION",
        title = "安防",
        phase = "v0.2",
        description = "先接入车辆位置、电子围栏和哨兵状态等可读字段。摄像头视频流依赖独立媒体通道，不纳入当前云端协议 SDK。",
        items = listOf(
            "位置与地址：经纬度逆地理编码、停车场信息与数据更新时间。",
            "哨兵与围栏：状态只读；写操作等待协议和车型能力验证。",
            "告警时间线：仅在能够获得真实事件时展示。",
            "摄像头：取流、鉴权与媒体链路后续单独评估。",
        ),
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
