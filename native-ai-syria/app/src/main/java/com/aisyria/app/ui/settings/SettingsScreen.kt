package com.aisyria.app.ui.settings

import androidx.compose.foundation.layout.*
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.aisyria.app.BuildConfig
import com.aisyria.app.data.SettingsStore
import com.aisyria.app.net.PollinationsClient
import kotlinx.coroutines.launch

@Composable
fun SettingsScreen(store: SettingsStore) {
    val theme by store.themeMode.collectAsState(initial = "system")
    val scope = rememberCoroutineScope()
    val client = remember { PollinationsClient() }

    var testing by remember { mutableStateOf(false) }
    var testResult by remember { mutableStateOf<String?>(null) }

    Column(
        Modifier
            .fillMaxSize()
            .verticalScroll(rememberScrollState())
            .padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(14.dp)
    ) {
        Text(
            "الإعدادات",
            style = MaterialTheme.typography.headlineSmall,
            fontWeight = FontWeight.ExtraBold
        )

        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("المظهر", style = MaterialTheme.typography.titleMedium)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    ThemeChip("تلقائي", theme == "system") {
                        scope.launch { store.setThemeMode("system") }
                    }
                    ThemeChip("نهاري", theme == "light") {
                        scope.launch { store.setThemeMode("light") }
                    }
                    ThemeChip("ليلي", theme == "dark") {
                        scope.launch { store.setThemeMode("dark") }
                    }
                }
            }
        }

        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text("المزود الحالي", style = MaterialTheme.typography.titleMedium)
                Text("Pollinations — مجاني بدون مفتاح", style = MaterialTheme.typography.bodyLarge)
                Text(
                    "الحدود: طلب واحد تقريباً كل 30 ثانية لكل IP. عند تجاوز الحد تظهر رسالة بدلاً من طلب الدفع.",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
                Text(
                    "لا يحتوي التطبيق على أي مفاتيح API.",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.primary
                )
            }
        }

        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text("اختبار الاتصال", style = MaterialTheme.typography.titleMedium)
                Button(
                    onClick = {
                        testing = true
                        testResult = null
                        scope.launch {
                            testResult = runCatching { client.ping() }.fold(
                                onSuccess = { "✅ الاتصال ناجح: $it" },
                                onFailure = { "❌ ${it.message}" }
                            )
                            testing = false
                        }
                    },
                    enabled = !testing
                ) {
                    if (testing) {
                        CircularProgressIndicator(Modifier.size(18.dp), strokeWidth = 2.dp)
                        Spacer(Modifier.width(8.dp))
                        Text("جارٍ الاختبار…")
                    } else {
                        Text("اختبار الاتصال من جهازك")
                    }
                }
                testResult?.let {
                    Text(it, style = MaterialTheme.typography.bodyMedium)
                }
            }
        }

        Card {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text("حول التطبيق", style = MaterialTheme.typography.titleMedium)
                Text("AI Syria ${BuildConfig.VERSION_NAME}", fontWeight = FontWeight.Bold)
                Text("ذكاء يصنع المستقبل 🇸🇾", color = MaterialTheme.colorScheme.primary)
                Text(
                    "تطبيق عربي مجاني. المحادثة تُحفظ محلياً على الجهاز.",
                    style = MaterialTheme.typography.bodySmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant
                )
            }
        }
    }
}

@Composable
private fun ThemeChip(label: String, selected: Boolean, onClick: () -> Unit) {
    FilterChip(
        selected = selected,
        onClick = onClick,
        label = { Text(label) }
    )
}
