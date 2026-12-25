package com.aisyria.app.net

import com.aisyria.app.ui.chat.UiMsg
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.flow.flowOn
import kotlinx.coroutines.withContext
import kotlinx.serialization.json.Json
import kotlinx.serialization.json.addJsonObject
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.contentOrNull
import kotlinx.serialization.json.jsonArray
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.jsonPrimitive
import kotlinx.serialization.json.put
import kotlinx.serialization.json.putJsonArray
import okhttp3.MediaType.Companion.toMediaType
import okhttp3.OkHttpClient
import okhttp3.Request
import okhttp3.RequestBody.Companion.toRequestBody
import java.io.IOException
import java.util.concurrent.TimeUnit

private const val BASE = "https://text.pollinations.ai/openai"
private const val MODEL = "openai-fast"
private const val SYSTEM_PROMPT =
    "أنت AI Syria، مساعد ذكي عربي مجاني. أجب بالعربية الفصحى المبسطة، وإذا كتب المستخدم باللهجة السورية فأجب بنفس اللهجة. كن موجزاً ودقيقاً ولا تخترع معلومات."

class PollinationsClient(
    private val http: OkHttpClient = OkHttpClient.Builder()
        .connectTimeout(20, TimeUnit.SECONDS)
        .readTimeout(120, TimeUnit.SECONDS)
        .build()
) {
    private val json = Json { ignoreUnknownKeys = true }
    private val jsonMedia = "application/json".toMediaType()

    fun streamChat(history: List<UiMsg>): Flow<String> = flow {
        val clean = history.filterNot { it.role == "assistant" && it.content.isBlank() }
        val payload = buildJsonObject {
            put("model", MODEL)
            putJsonArray("messages") {
                addJsonObject {
                    put("role", "system")
                    put("content", SYSTEM_PROMPT)
                }
                clean.forEach { m ->
                    addJsonObject {
                        put("role", m.role)
                        put("content", m.content)
                    }
                }
            }
            put("stream", true)
        }

        val request = Request.Builder()
            .url(BASE)
            .header("Accept", "text/event-stream")
            .header("Referer", "https://aisyria.app")
            .post(payload.toString().toRequestBody(jsonMedia))
            .build()

        http.newCall(request).execute().use { response ->
            if (!response.isSuccessful) {
                val err = response.body?.string().orEmpty().take(300)
                throw IOException("خطأ ${response.code}: $err")
            }

            val body = response.body ?: throw IOException("استجابة فارغة")
            val contentType = response.header("Content-Type").orEmpty()

            if (!contentType.contains("text/event-stream")) {
                val raw = body.string()
                extractContent(raw)?.let { if (it.isNotBlank()) emit(it) }
                return@flow
            }

            val source = body.source()
            while (!source.exhausted()) {
                val line = source.readUtf8Line() ?: break
                val trimmed = line.trim()
                if (!trimmed.startsWith("data:")) continue
                val data = trimmed.removePrefix("data:").trim()
                if (data == "[DONE]") break
                val delta = runCatching {
                    json.parseToJsonElement(data).jsonObject["choices"]?.jsonArray
                        ?.firstOrNull()?.jsonObject
                        ?.get("delta")?.jsonObject
                        ?.get("content")?.jsonPrimitive?.contentOrNull
                }.getOrNull()
                if (!delta.isNullOrEmpty()) emit(delta)
            }
        }
    }.flowOn(Dispatchers.IO)

    private fun extractContent(raw: String): String? = runCatching {
        json.parseToJsonElement(raw).jsonObject["choices"]?.jsonArray
            ?.firstOrNull()?.jsonObject
            ?.get("message")?.jsonObject
            ?.get("content")?.jsonPrimitive?.contentOrNull
    }.getOrNull()

    suspend fun ping(): String = withContext(Dispatchers.IO) {
        val payload = buildJsonObject {
            put("model", MODEL)
            putJsonArray("messages") {
                addJsonObject {
                    put("role", "user")
                    put("content", "قل: جاهز")
                }
            }
            put("stream", false)
        }
        val request = Request.Builder()
            .url(BASE)
            .header("Referer", "https://aisyria.app")
            .post(payload.toString().toRequestBody(jsonMedia))
            .build()

        http.newCall(request).execute().use { response ->
            val raw = response.body?.string().orEmpty()
            if (!response.isSuccessful) throw IOException("HTTP ${response.code}: ${raw.take(200)}")
            extractContent(raw)?.takeIf { it.isNotBlank() } ?: raw.take(120)
        }
    }
}
