package com.tange.ai.rapid_kit_example

import android.content.SharedPreferences
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class SafePreferencesStoreTest {
    private class FakeSharedPreferences(private val values: Map<String, Any?>) : SharedPreferences {
        override fun getAll(): MutableMap<String, *> = values.toMutableMap()

        override fun getString(key: String?, defValue: String?): String? {
            if (!values.containsKey(key)) return defValue
            return values[key] as String?
        }

        override fun getStringSet(key: String?, defValues: MutableSet<String>?): MutableSet<String>? = defValues

        override fun getInt(key: String?, defValue: Int): Int {
            if (!values.containsKey(key)) return defValue
            return values[key] as Int
        }

        override fun getLong(key: String?, defValue: Long): Long = defValue

        override fun getFloat(key: String?, defValue: Float): Float = defValue

        override fun getBoolean(key: String?, defValue: Boolean): Boolean {
            if (!values.containsKey(key)) return defValue
            return values[key] as Boolean
        }

        override fun contains(key: String?): Boolean = values.containsKey(key)

        override fun edit(): SharedPreferences.Editor = throw UnsupportedOperationException()

        override fun registerOnSharedPreferenceChangeListener(
            listener: SharedPreferences.OnSharedPreferenceChangeListener?,
        ) = Unit

        override fun unregisterOnSharedPreferenceChangeListener(
            listener: SharedPreferences.OnSharedPreferenceChangeListener?,
        ) = Unit
    }

    @Test
    fun fallsBackToDefaultOnIntTypeConflictWithoutLeakingValue() {
        val secretValue = "legacy-secret-value-123"
        val prefs = FakeSharedPreferences(mapOf("rapid_sample_api_env" to secretValue))
        val warnings = mutableListOf<String>()

        val result = SafePreferencesStore.getInt(prefs, "rapid_sample_api_env", 0) { warnings.add(it) }

        assertEquals(0, result)
        assertEquals(1, warnings.size)
        assertTrue(warnings[0].contains("rapid_sample_api_env"))
        assertTrue(warnings[0].contains("expected=Int"))
        assertTrue(warnings[0].contains("actual=String"))
        assertFalse(warnings[0].contains(secretValue))
    }

    @Test
    fun fallsBackToDefaultOnStringAndBoolTypeConflicts() {
        val prefs = FakeSharedPreferences(
            mapOf(
                "rapid_sample_user_access_token" to 123456,
                "rapid_sample_agreement_status_privacy" to "true",
            )
        )
        val warnings = mutableListOf<String>()

        val token = SafePreferencesStore.getString(prefs, "rapid_sample_user_access_token", "") { warnings.add(it) }
        val agreed = SafePreferencesStore.getBool(prefs, "rapid_sample_agreement_status_privacy", false) { warnings.add(it) }

        assertEquals("", token)
        assertFalse(agreed)
        assertEquals(2, warnings.size)
        assertTrue(warnings[0].contains("expected=String"))
        assertTrue(warnings[0].contains("actual=Integer"))
        assertFalse(warnings[0].contains("123456"))
        assertTrue(warnings[1].contains("expected=Boolean"))
        assertTrue(warnings[1].contains("actual=String"))
    }

    @Test
    fun returnsStoredValuesWhenTypesMatch() {
        val prefs = FakeSharedPreferences(
            mapOf(
                "rapid_sample_api_env" to 2,
                "rapid_sample_app_id" to "5920020",
                "rapid_sample_agreement_status_privacy" to true,
            )
        )
        val warnings = mutableListOf<String>()

        assertEquals(2, SafePreferencesStore.getInt(prefs, "rapid_sample_api_env", 0) { warnings.add(it) })
        assertEquals("5920020", SafePreferencesStore.getString(prefs, "rapid_sample_app_id", "") { warnings.add(it) })
        assertTrue(SafePreferencesStore.getBool(prefs, "rapid_sample_agreement_status_privacy", false) { warnings.add(it) })
        assertTrue(warnings.isEmpty())
    }
}
