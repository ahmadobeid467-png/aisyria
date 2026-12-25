package com.aisyria.app.ui

import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.outlined.ChatBubbleOutline
import androidx.compose.material.icons.outlined.Settings
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.runtime.*
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.unit.LayoutDirection
import com.aisyria.app.data.SettingsStore
import com.aisyria.app.ui.chat.ChatScreen
import com.aisyria.app.ui.settings.SettingsScreen

private data class AppTab(
    val label: String,
    val icon: ImageVector,
    val content: @Composable () -> Unit
)

@Composable
fun AppRoot(store: SettingsStore) {
    var index by rememberSaveable { mutableIntStateOf(0) }

    val tabs = listOf(
        AppTab("محادثة", Icons.Outlined.ChatBubbleOutline) { ChatScreen() },
        AppTab("إعدادات", Icons.Outlined.Settings) { SettingsScreen(store) }
    )

    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Rtl) {
        Scaffold(
            bottomBar = {
                NavigationBar {
                    tabs.forEachIndexed { i, tab ->
                        NavigationBarItem(
                            selected = index == i,
                            onClick = { index = i },
                            icon = { Icon(tab.icon, contentDescription = tab.label) },
                            label = { Text(tab.label) }
                        )
                    }
                }
            }
        ) { innerPadding ->
            Box(
                Modifier
                    .fillMaxSize()
                    .padding(innerPadding)
            ) {
                tabs[index].content()
            }
        }
    }
}
