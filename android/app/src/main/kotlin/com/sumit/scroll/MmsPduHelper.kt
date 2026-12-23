package com.sumit.scroll

import android.content.Context
import android.net.Uri
import androidx.core.content.FileProvider
import java.io.ByteArrayOutputStream
import java.io.File
import java.nio.charset.StandardCharsets
import java.util.UUID

/**
 * Lightweight WAP/MMS PDU builder and notification-indication parser so
 * outgoing MMS via SmsManager.sendMultimediaMessage and incoming WAP push
 * previews have zero external library dependencies.
 */
object MmsPduHelper {
    data class ParsedWapPush(
        val transactionId: String?,
        val contentLocation: String?,
        val from: String?,
        val subject: String?,
    )

    /**
     * Builds a minimal WAP `m-send-req` binary PDU file containing optional text
     * and attachment parts, returning a [FileProvider] content URI.
     */
    fun buildSendReqPduUri(
        context: Context,
        addresses: List<String>,
        body: String?,
        attachmentUris: List<String>,
    ): Uri {
        val out = ByteArrayOutputStream()
        // X-Mms-Message-Type (0x8C) = m-send-req (0x80)
        out.write(0x8C)
        out.write(0x80)
        // X-Mms-Transaction-ID (0x98) = ASCII null-terminated string
        out.write(0x98)
        writeTextString(out, UUID.randomUUID().toString().take(16))
        // X-Mms-MMS-Version (0x8D) = 1.2 (0x92)
        out.write(0x8D)
        out.write(0x92)
        // From (0x89) = Insert-address-token (0x01, 0x81)
        out.write(0x89)
        out.write(0x01)
        out.write(0x81)
        // To (0x97) for each recipient
        for (addr in addresses) {
            val clean = addr.trim()
            if (clean.isEmpty()) continue
            out.write(0x97)
            val formatted = if (clean.contains("@")) clean else "$clean/TYPE=PLMN"
            writeEncodedString(out, formatted)
        }
        // Content-Type (0x84) = application/vnd.wap.multipart.mixed (0x23 -> 0xA3)
        out.write(0x84)
        out.write(0xA3)

        // Multipart body
        val parts = mutableListOf<Triple<String, String, ByteArray>>()
        if (!body.isNullOrBlank()) {
            parts.add(
                Triple(
                    "text/plain",
                    "text.txt",
                    body.toByteArray(StandardCharsets.UTF_8),
                )
            )
        }
        for ((index, rawUri) in attachmentUris.withIndex()) {
            val uri = Uri.parse(rawUri)
            val mimeType = context.contentResolver.getType(uri) ?: "application/octet-stream"
            val bytes = try {
                context.contentResolver.openInputStream(uri)?.use { it.readBytes() }
            } catch (_: Throwable) {
                null
            }
            if (bytes != null && bytes.isNotEmpty()) {
                val name = uri.lastPathSegment?.takeIf { it.isNotBlank() } ?: "part_$index"
                parts.add(Triple(mimeType, name, bytes))
            }
        }

        writeUintVar(out, parts.size)
        for ((mime, name, data) in parts) {
            val headersOut = ByteArrayOutputStream()
            // Content-Type with charset/name header
            writeTextString(headersOut, mime)
            // Content-Location (0x8E) optional name
            headersOut.write(0x8E)
            writeTextString(headersOut, name)
            val headerBytes = headersOut.toByteArray()
            writeUintVar(out, headerBytes.size)
            writeUintVar(out, data.size)
            out.write(headerBytes)
            out.write(data)
        }

        val mmsDir = File(context.cacheDir, "mms").apply { mkdirs() }
        val pduFile = File(mmsDir, "send_${System.currentTimeMillis()}.pdu")
        pduFile.writeBytes(out.toByteArray())
        return FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            pduFile,
        )
    }

    /**
     * Best-effort extraction of basic printable metadata from an incoming
     * WAP Push `m-notification-ind` PDU without throwing on vendor quirks.
     */
    fun parseWapPushSummary(pduData: ByteArray?): ParsedWapPush {
        if (pduData == null || pduData.isEmpty()) {
            return ParsedWapPush(null, null, null, null)
        }
        // Scan ASCII sequences for Content-Location URL or sender tokens.
        val ascii = String(pduData, StandardCharsets.ISO_8859_1)
        val urlMatch = Regex("""https?://[^\u0000-\u001F\s]+""").find(ascii)?.value
        val phoneMatch = Regex("""(\+?\d{7,15})/TYPE=PLMN""").find(ascii)?.groupValues?.getOrNull(1)
        return ParsedWapPush(
            transactionId = null,
            contentLocation = urlMatch,
            from = phoneMatch,
            subject = null,
        )
    }

    private fun writeTextString(out: ByteArrayOutputStream, text: String) {
        val bytes = text.toByteArray(StandardCharsets.UTF_8)
        if (bytes.isNotEmpty() && (bytes[0].toInt() and 0xFF) >= 0x80) {
            out.write(0x7F)
        }
        out.write(bytes)
        out.write(0x00)
    }

    private fun writeEncodedString(out: ByteArrayOutputStream, text: String) {
        val bytes = text.toByteArray(StandardCharsets.UTF_8)
        // Length + Charset (UTF-8 = 106 -> 0xEA) + string + null
        val total = 1 + bytes.size + 1
        if (total < 31) {
            out.write(total)
        } else {
            out.write(31)
            writeUintVar(out, total)
        }
        out.write(0xEA)
        out.write(bytes)
        out.write(0x00)
    }

    private fun writeUintVar(out: ByteArrayOutputStream, value: Int) {
        var v = value
        val buf = ByteArray(5)
        var count = 0
        do {
            buf[count++] = (v and 0x7F).toByte()
            v = v ushr 7
        } while (v > 0 && count < 5)
        for (i in count - 1 downTo 0) {
            var b = buf[i].toInt() and 0x7F
            if (i > 0) b = b or 0x80
            out.write(b)
        }
    }
}
