package com.aisyria.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import com.aisyria.app.data.SettingsStore
import com.aisyria.app.ui.AppRoot
import com.aisyria.app.ui.theme.AISyriaTheme

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            val store = remember { SettingsStore(applicationContext) }
            val theme by store.themeMode.collectAsState(initial = "system")
            AISyriaTheme(themeMode = theme) {
                AppRoot(store)
            }
        }
    }
}
