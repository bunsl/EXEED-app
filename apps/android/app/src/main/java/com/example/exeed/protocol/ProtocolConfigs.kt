package com.example.exeed.protocol

import com.example.exeed.BuildConfig

/**
 * App-level protocol parameters are injected at build time from environment
 * variables, never from the repository. Values are intentionally empty by
 * default, which disables cloud mode.
 */
object ProtocolConfigs {
    fun fromBuildConfig(): ExeedProtocolConfig {
        return ExeedProtocolConfig(
            eappAppId = BuildConfig.EXEED_EAPP_APP_ID,
            eappSecret = BuildConfig.EXEED_EAPP_SECRET,
            tspAppId = BuildConfig.EXEED_TSP_APP_ID,
            tspSecret = BuildConfig.EXEED_TSP_SECRET,
            eappBaseUrl = BuildConfig.EXEED_EAPP_BASE_URL.ifBlank {
                "https://eapp-gw.lionaitech.com"
            },
            tspBaseUrl = BuildConfig.EXEED_TSP_BASE_URL.ifBlank {
                "https://cloudrivechery.mychery.com"
            },
        )
    }

    fun isConfigured(config: ExeedProtocolConfig): Boolean {
        return config.eappAppId.isNotBlank() &&
            config.eappSecret.isNotBlank() &&
            config.tspAppId.isNotBlank() &&
            config.tspSecret.isNotBlank()
    }
}
