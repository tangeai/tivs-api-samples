package com.tange.ai.rapid_kit_example

import android.content.SharedPreferences
import android.util.Log

internal object SafePreferencesStore {
    private const val TAG = "SafePreferencesStore"

    private fun resolveActualType(prefs: SharedPreferences, key: String): String {
        return try {
            prefs.all[key]?.javaClass?.simpleName ?: "null"
        } catch (_: RuntimeException) {
            "unknown"
        }
    }

    private fun formatTypeMismatch(
        prefs: SharedPreferences,
        key: String,
        expectedType: String,
    ): String {
        val actualType = resolveActualType(prefs, key)
        return "[SafePreferencesStore] type mismatch, key=$key, expected=$expectedType, actual=$actualType, fallback=default"
    }

    fun getInt(
        prefs: SharedPreferences,
        key: String,
        defaultValue: Int,
        warn: (String) -> Unit = { message -> Log.w(TAG, message) },
    ): Int {
        return try {
            prefs.getInt(key, defaultValue)
        } catch (_: ClassCastException) {
            warn(formatTypeMismatch(prefs, key, "Int"))
            defaultValue
        }
    }

    fun getString(
        prefs: SharedPreferences,
        key: String,
        defaultValue: String,
        warn: (String) -> Unit = { message -> Log.w(TAG, message) },
    ): String {
        return try {
            prefs.getString(key, defaultValue) ?: defaultValue
        } catch (_: ClassCastException) {
            warn(formatTypeMismatch(prefs, key, "String"))
            defaultValue
        }
    }

    fun getBool(
        prefs: SharedPreferences,
        key: String,
        defaultValue: Boolean,
        warn: (String) -> Unit = { message -> Log.w(TAG, message) },
    ): Boolean {
        return try {
            prefs.getBoolean(key, defaultValue)
        } catch (_: ClassCastException) {
            warn(formatTypeMismatch(prefs, key, "Boolean"))
            defaultValue
        }
    }
}
