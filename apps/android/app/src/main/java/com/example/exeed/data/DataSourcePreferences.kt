package com.example.exeed.data

import android.content.Context

enum class DataSourceMode {
    DEMO,
    CLOUD,
}

class DataSourcePreferences(context: Context) {
    private val preferences = context.applicationContext
        .getSharedPreferences(PREFERENCES_NAME, Context.MODE_PRIVATE)

    var mode: DataSourceMode
        get() = if (preferences.getString(KEY_MODE, MODE_DEMO) == MODE_CLOUD) {
            DataSourceMode.CLOUD
        } else {
            DataSourceMode.DEMO
        }
        set(value) {
            preferences.edit()
                .putString(KEY_MODE, if (value == DataSourceMode.CLOUD) MODE_CLOUD else MODE_DEMO)
                .apply()
        }

    var autoRefresh: Boolean
        get() = preferences.getBoolean(KEY_AUTO_REFRESH, true)
        set(value) {
            preferences.edit().putBoolean(KEY_AUTO_REFRESH, value).apply()
        }

    var themeMode: String
        get() = preferences.getString(KEY_THEME_MODE, "auto") ?: "auto"
        set(value) {
            preferences.edit().putString(KEY_THEME_MODE, value).apply()
        }

    private companion object {
        const val PREFERENCES_NAME = "exeed.data_source"
        const val KEY_MODE = "mode"
        const val KEY_AUTO_REFRESH = "auto_refresh"
        const val KEY_THEME_MODE = "theme_mode"
        const val MODE_DEMO = "demo"
        const val MODE_CLOUD = "cloud"
    }
}
