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
     * Reads the outgoing text + attachments into [MmsPart]s once, so the same
     * parts go into the PDU and into the Telephony provider (so the sent
     * bubble shows its text and pictures).
     */
    fun collectParts(
        context: Context,
        body: String?,
        attachmentUris: List<String>,
    ): List<MmsPart> {
        val parts = mutableListOf<MmsPart>()
        if (!body.isNullOrBlank()) {
            parts.add(
                MmsPart(
                    contentType = "text/plain",
                    name = "text.txt",
                    charset = MmsPdu.CHARSET_UTF8,
                    data = body.toByteArray(StandardCharsets.UTF_8),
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
                parts.add(MmsPart(mimeType, name, null, bytes))
            }
        }
        return parts
    }

    /**
     * Builds a minimal WAP `m-send-req` binary PDU file from [parts],
     * returning a [FileProvider] content URI.
     */
    fun buildSendReqPduUri(
        context: Context,
        addresses: List<String>,
        parts: List<MmsPart>,
    ): Uri {
        val bytes = encodeSendReq(addresses, parts, UUID.randomUUID().toString().take(16))
        val mmsDir = File(context.cacheDir, "mms").apply { mkdirs() }
        val pduFile = File(mmsDir, "send_${System.currentTimeMillis()}.pdu")
        pduFile.writeBytes(bytes)
        return FileProvider.getUriForFile(
            context,
            "${context.packageName}.fileprovider",
            pduFile,
        )
    }

    /** Pure encoder (no Android types) so it can be unit-tested. */
    fun encodeSendReq(
        addresses: List<String>,
        parts: List<MmsPart>,
        transactionId: String,
    ): ByteArray {
        val out = ByteArrayOutputStream()
        // X-Mms-Message-Type (0x8C) = m-send-req (0x80)
        out.write(0x8C)
        out.write(0x80)
        // X-Mms-Transaction-ID (0x98) = ASCII null-terminated string
        out.write(0x98)
        writeTextString(out, transactionId)
        // X-Mms-MMS-Version (0x8D) = 1.2 (0x92)
        out.write(0x8D)
        out.write(0x92)
        // From (0x89) = value-length 1 + Insert-address-token (0x81)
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

        writeUintVar(out, parts.size)
        for (part in parts) {
            val headersOut = ByteArrayOutputStream()
            if (part.charset != null) {
                // Content-general-form: length, media, Charset param.
                val media = ByteArrayOutputStream()
                if (part.isText) media.write(0x83) else writeTextString(media, part.contentType)
                media.write(0x81) // Charset parameter
                if (part.charset in 0..127) {
                    media.write(0x80 or part.charset)
                } else {
                    media.write(0x02)
                    media.write((part.charset shr 8) and 0xFF)
                    media.write(part.charset and 0xFF)
                }
                val mediaBytes = media.toByteArray()
                if (mediaBytes.size < 31) {
                    headersOut.write(mediaBytes.size)
                } else {
                    headersOut.write(31)
                    writeUintVar(headersOut, mediaBytes.size)
                }
                headersOut.write(mediaBytes)
            } else {
                writeTextString(headersOut, part.contentType)
            }
            // Content-Location (0x8E) with the part name
            headersOut.write(0x8E)
            writeTextString(headersOut, part.name ?: "part")
            val headerBytes = headersOut.toByteArray()
            writeUintVar(out, headerBytes.size)
            writeUintVar(out, part.data.size)
            out.write(headerBytes)
            out.write(part.data)
        }
        return out.toByteArray()
    }

    /** Kept for callers that only need a preview; see [MmsPdu.parseNotificationInd]. */
    fun parseWapPushSummary(pduData: ByteArray?): ParsedWapPush {
        val n = MmsPdu.parseNotificationInd(pduData)
        return ParsedWapPush(n.transactionId, n.contentLocation, n.from, n.subject)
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
