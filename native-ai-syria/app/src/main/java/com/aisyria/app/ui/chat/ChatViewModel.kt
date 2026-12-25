package com.aisyria.app.ui.chat

import android.app.Application
import androidx.lifecycle.AndroidViewModel
import androidx.lifecycle.viewModelScope
import com.aisyria.app.data.SettingsStore
import com.aisyria.app.net.PollinationsClient
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.launch
import kotlinx.serialization.Serializable
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json

@Serializable
data class UiMsg(val role: String, val content: String)

data class ChatUiState(
    val messages: List<UiMsg> = emptyList(),
    val input: String = "",
    val streaming: Boolean = false,
    val error: String? = null,
    val loaded: Boolean = false
)

class ChatViewModel(app: Application) : AndroidViewModel(app) {
    private val store = SettingsStore(app)
    private val client = PollinationsClient()
    private val json = Json { ignoreUnknownKeys = true }

    private val _state = MutableStateFlow(ChatUiState())
    val state: StateFlow<ChatUiState> = _state.asStateFlow()

    init {
        viewModelScope.launch {
            val raw = store.conversationJson.first()
            val saved = runCatching {
                json.decodeFromString<List<UiMsg>>(raw)
            }.getOrDefault(emptyList()).filterNot {
                it.role == "assistant" && it.content.isBlank()
            }
            _state.update { it.copy(messages = saved, loaded = true) }
        }
    }

    fun onInput(value: String) {
        _state.update { it.copy(input = value) }
    }

    fun send() {
        val text = _state.value.input.trim()
        if (text.isEmpty() || _state.value.streaming) return

        val userMsg = UiMsg("user", text)
        val assistantMsg = UiMsg("assistant", "")

        _state.update {
            it.copy(
                messages = it.messages + userMsg + assistantMsg,
                input = "",
                streaming = true,
                error = null
            )
        }

        viewModelScope.launch {
            try {
                val history = _state.value.messages.dropLast(1)
                client.streamChat(history).collect { delta ->
                    _state.update { st ->
                        val msgs = st.messages.toMutableList()
                        val last = msgs.lastIndex
                        msgs[last] = msgs[last].copy(content = msgs[last].content + delta)
                        st.copy(messages = msgs)
                    }
                }
            } catch (e: Exception) {
                _state.update { st ->
                    val msgs = st.messages.toMutableList()
                    if (msgs.isNotEmpty() &&
                        msgs.last().role == "assistant" &&
                        msgs.last().content.isBlank()
                    ) {
                        msgs.removeAt(msgs.lastIndex)
                    }
                    st.copy(
                        messages = msgs,
                        error = e.message ?: "تعذر الاتصال بالخدمة"
                    )
                }
            } finally {
                _state.update { it.copy(streaming = false) }
                save()
            }
        }
    }

    fun clear() {
        _state.update { it.copy(messages = emptyList(), error = null) }
        viewModelScope.launch { store.setConversationJson("[]") }
    }

    private fun save() {
        viewModelScope.launch {
            runCatching {
                store.setConversationJson(json.encodeToString(_state.value.messages))
            }
        }
    }
}
