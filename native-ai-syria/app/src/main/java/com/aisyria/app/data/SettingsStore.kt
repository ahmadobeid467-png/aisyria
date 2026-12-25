package com.aisyria.app.data

import android.content.Context
import androidx.datastore.preferences.core.edit
import androidx.datastore.preferences.core.stringPreferencesKey
import androidx.datastore.preferences.preferencesDataStore
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.map

private val Context.dataStore by preferencesDataStore(name = "ai_syria_store")

class SettingsStore(private val context: Context) {
    private val themeKey = stringPreferencesKey("theme_mode")
    private val conversationKey = stringPreferencesKey("conversation_json")

    val themeMode: Flow<String> = context.dataStore.data.map { it[themeKey] ?: "system" }
    val conversationJson: Flow<String> = context.dataStore.data.map { it[conversationKey] ?: "[]" }

    suspend fun setThemeMode(value: String) {
        context.dataStore.edit { it[themeKey] = value }
    }

    suspend fun setConversationJson(value: String) {
        context.dataStore.edit { it[conversationKey] = value }
    }
}
