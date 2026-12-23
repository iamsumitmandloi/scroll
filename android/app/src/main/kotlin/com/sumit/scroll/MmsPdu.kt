package com.sumit.scroll

import java.nio.charset.Charset
import java.nio.charset.StandardCharsets

/**
 * One part of an MMS (text, image, SMIL, ...).
 * Pure JVM, no Android types, so it can be unit-tested off-device.
 */
class MmsPart(
    val contentType: String,
    val name: String?,
    val charset: Int?,
    val data: ByteArray,
) {
    val isText: Boolean get() = contentType.startsWith("text/plain", ignoreCase = true)
    val isSmil: Boolean get() = contentType.equals("application/smil", ignoreCase = true)

    /** Decoded text for text/plain and SMIL parts, else null. */
    fun textOrNull(): String? =
        if (isText || isSmil) String(data, MmsPdu.charsetFor(charset)) else null
}

/** Fields we need from an incoming `m-notification-ind` (the WAP push). */
data class MmsNotificationInd(
    val transactionId: String?,
    val contentLocation: String?,
    val from: String?,
    val subject: String?,
    val messageSize: Long?,
    val expirySeconds: Long?,
)

/** A downloaded `m-retrieve-conf`: headers plus decoded parts. */
data class MmsRetrieveConf(
    val from: String?,
    val to: List<String>,
    val cc: List<String>,
    val subject: String?,
    val dateSeconds: Long?,
    val messageId: String?,
    val transactionId: String?,
    val contentType: String?,
    val parts: List<MmsPart>,
)

/**
 * Minimal WAP/MMS (OMA MMS 1.2 encapsulation over WSP) decoder for the two
 * PDUs a default SMS app must read: the push notification and the downloaded
 * message. Unknown headers are skipped with the generic WSP value rules, so
 * vendor extras don't break parsing.
 */
object MmsPdu {
    // MMS header field codes (with the 0x80 "short" bit set).
    private const val H_BCC = 0x81
    private const val H_CC = 0x82
    private const val H_CONTENT_LOCATION = 0x83
    private const val H_CONTENT_TYPE = 0x84
    private const val H_DATE = 0x85
    private const val H_EXPIRY = 0x88
    private const val H_FROM = 0x89
    private const val H_MESSAGE_ID = 0x8B
    private const val H_MESSAGE_SIZE = 0x8E
    private const val H_SUBJECT = 0x96
    private const val H_TO = 0x97
    private const val H_TRANSACTION_ID = 0x98

    // WSP part header field codes.
    private const val P_CONTENT_LOCATION = 0x8E
    private const val P_CONTENT_ID = 0xC0

    // WSP content-type parameter codes (without the 0x80 bit).
    private const val PARAM_CHARSET = 0x01
    private const val PARAM_NAME_OLD = 0x05
    private const val PARAM_NAME = 0x17

    const val CHARSET_UTF8 = 106

    fun charsetFor(code: Int?): Charset = when (code) {
        3 -> StandardCharsets.US_ASCII
        4 -> StandardCharsets.ISO_8859_1
        1000 -> StandardCharsets.UTF_16BE // ISO-10646-UCS-2
        1013 -> StandardCharsets.UTF_16BE
        1014 -> StandardCharsets.UTF_16LE
        1015 -> StandardCharsets.UTF_16
        else -> StandardCharsets.UTF_8
    }

    /** WSP well-known media types (WAP-230 Appendix A), the ones MMS uses. */
    private val WELL_KNOWN = mapOf(
        0x00 to "*/*", 0x01 to "text/*", 0x02 to "text/html", 0x03 to "text/plain",
        0x06 to "text/x-vCalendar", 0x07 to "text/x-vCard", 0x08 to "text/vnd.wap.wml",
        0x0B to "multipart/*", 0x0C to "multipart/mixed", 0x0F to "multipart/alternative",
        0x10 to "application/*", 0x1C to "image/*", 0x1D to "image/gif", 0x1E to "image/jpeg",
        0x1F to "image/tiff", 0x20 to "image/png", 0x21 to "image/vnd.wap.wbmp",
        0x22 to "application/vnd.wap.multipart.*",
        0x23 to "application/vnd.wap.multipart.mixed",
        0x26 to "application/vnd.wap.multipart.alternative",
        0x27 to "application/xml", 0x28 to "text/xml",
        0x33 to "application/vnd.wap.multipart.related",
        0x3E to "application/vnd.wap.mms-message",
    )

    private fun wellKnown(code: Int): String = WELL_KNOWN[code] ?: "application/octet-stream"

    /** Removes the `/TYPE=PLMN` style suffix carriers put on addresses. */
    fun cleanAddress(raw: String?): String? {
        val s = raw?.trim().orEmpty()
        if (s.isEmpty() || s == "insert-address-token") return null
        val slash = s.indexOf("/TYPE=", ignoreCase = true)
        return if (slash >= 0) s.substring(0, slash) else s
    }

    fun parseNotificationInd(bytes: ByteArray?): MmsNotificationInd {
        if (bytes == null || bytes.isEmpty()) {
            return MmsNotificationInd(null, null, null, null, null, null)
        }
        val r = Reader(bytes)
        var trId: String? = null
        var location: String? = null
        var from: String? = null
        var subject: String? = null
        var size: Long? = null
        var expiry: Long? = null
        try {
            while (r.hasMore()) {
                val field = r.u8()
                if (field and 0x80 == 0) {
                    r.back(); r.textString(); r.skipValue(); continue
                }
                when (field) {
                    H_TRANSACTION_ID -> trId = r.textString()
                    H_CONTENT_LOCATION -> location = r.textString()
                    H_FROM -> from = r.fromValue()
                    H_SUBJECT -> subject = r.encodedString()
                    H_MESSAGE_SIZE -> size = r.longInt()
                    H_EXPIRY -> expiry = r.expiryValue()
                    else -> r.skipValue()
                }
            }
        } catch (_: Throwable) {
            // Keep whatever we got; vendor quirks shouldn't drop the MMS.
        }
        return MmsNotificationInd(trId, location, cleanAddress(from), subject, size, expiry)
    }

    /** Returns null when the bytes aren't a usable MMS. */
    fun parseRetrieveConf(bytes: ByteArray?): MmsRetrieveConf? {
        if (bytes == null || bytes.isEmpty()) return null
        val r = Reader(bytes)
        var from: String? = null
        val to = mutableListOf<String>()
        val cc = mutableListOf<String>()
        var subject: String? = null
        var date: Long? = null
        var messageId: String? = null
        var trId: String? = null
        var contentType: ContentType? = null
        return try {
            while (r.hasMore() && contentType == null) {
                val field = r.u8()
                if (field and 0x80 == 0) {
                    r.back(); r.textString(); r.skipValue(); continue
                }
                when (field) {
                    H_FROM -> from = r.fromValue()
                    H_TO -> cleanAddress(r.encodedString())?.let(to::add)
                    H_CC -> cleanAddress(r.encodedString())?.let(cc::add)
                    H_BCC -> r.encodedString()
                    H_SUBJECT -> subject = r.encodedString()
                    H_DATE -> date = r.longInt()
                    H_MESSAGE_ID -> messageId = r.textString()
                    H_TRANSACTION_ID -> trId = r.textString()
                    // Content-Type is always the last header; the body follows.
                    H_CONTENT_TYPE -> contentType = r.contentType()
                    else -> r.skipValue()
                }
            }
            val ct = contentType ?: return null
            val parts = if (ct.media.contains("multipart", ignoreCase = true)) {
                r.multipartBody()
            } else {
                // Single-part MMS: the rest of the PDU is the content.
                listOf(MmsPart(ct.media, ct.name, ct.charset, r.rest()))
            }
            MmsRetrieveConf(
                from = cleanAddress(from),
                to = to,
                cc = cc,
                subject = subject,
                dateSeconds = date,
                messageId = messageId,
                transactionId = trId,
                contentType = ct.media,
                parts = parts,
            )
        } catch (_: Throwable) {
            null
        }
    }

    private class ContentType(val media: String, val charset: Int?, val name: String?)

    private class Reader(private val b: ByteArray) {
        private var pos = 0

        fun hasMore() = pos < b.size
        fun back() { pos-- }
        fun peek() = b[pos].toInt() and 0xFF
        fun u8() = b[pos++].toInt() and 0xFF
        fun rest(): ByteArray = b.copyOfRange(pos, b.size).also { pos = b.size }

        fun uintvar(): Long {
            var result = 0L
            repeat(5) {
                val c = u8()
                result = (result shl 7) or (c and 0x7F).toLong()
                if (c and 0x80 == 0) return result
            }
            return result
        }

        fun valueLength(): Int {
            val c = u8()
            return when {
                c < 31 -> c
                c == 31 -> uintvar().toInt()
                else -> throw IllegalStateException("not a value-length: $c")
            }
        }

        /** Text-string or quoted-string, NUL terminated. */
        fun textString(): String = textString(StandardCharsets.UTF_8)

        private fun textString(cs: Charset, end: Int = b.size): String {
            if (pos < end && (peek() == 0x7F || peek() == 0x22)) pos++
            val start = pos
            while (pos < end && b[pos].toInt() != 0) pos++
            val s = String(b, start, pos - start, cs)
            if (pos < end) pos++ // NUL
            return s
        }

        fun longInt(): Long {
            val len = u8()
            var r = 0L
            repeat(len) { r = (r shl 8) or u8().toLong() }
            return r
        }

        fun integerValue(): Long = if (peek() >= 0x80) (u8() and 0x7F).toLong() else longInt()

        /** Encoded-string-value: plain text, or length + charset + text. */
        fun encodedString(): String {
            if (peek() > 31) return textString()
            val len = valueLength()
            val end = pos + len
            val cs = charsetFor(integerValue().toInt())
            val s = textString(cs, end)
            pos = end
            return s
        }

        /** From: value-length, then address-present (0x80) + address, or insert-address (0x81). */
        fun fromValue(): String? {
            val len = valueLength()
            val end = pos + len
            val token = u8()
            val addr = if (token == 0x80) encodedString() else null
            pos = end
            return addr
        }

        /** Expiry: value-length, absolute (0x80) or relative (0x81) token, long/short int. */
        fun expiryValue(): Long {
            val len = valueLength()
            val end = pos + len
            u8() // token
            val v = integerValue()
            pos = end
            return v
        }

        /** Generic WSP value skip (WAP-230 8.4.1.2). */
        fun skipValue() {
            val c = peek()
            when {
                c <= 30 -> { u8(); pos += c }
                c == 31 -> { u8(); pos += uintvar().toInt() }
                c < 128 -> textString()
                else -> u8()
            }
        }

        fun contentType(): ContentType {
            val c = peek()
            if (c >= 0x80) return ContentType(wellKnown(u8() and 0x7F), null, null)
            if (c >= 32) return ContentType(textString(), null, null)
            val len = valueLength()
            val end = pos + len
            val media = when {
                peek() >= 0x80 -> wellKnown(u8() and 0x7F)
                peek() >= 32 -> textString()
                else -> wellKnown(longInt().toInt())
            }
            var charset: Int? = null
            var name: String? = null
            while (pos < end) {
                val p = peek()
                if (p >= 0x80) {
                    when (u8() and 0x7F) {
                        PARAM_CHARSET -> charset = integerValue().toInt()
                        PARAM_NAME, PARAM_NAME_OLD -> name = textString()
                        else -> skipValue()
                    }
                } else {
                    // Untyped parameter: token-text then value.
                    val key = textString()
                    if (pos >= end) break
                    val v = if (peek() in 32..127) textString() else { skipValue(); null }
                    if (key.equals("name", ignoreCase = true) && v != null) name = v
                }
            }
            pos = end
            return ContentType(media, charset, name)
        }

        fun multipartBody(): List<MmsPart> {
            val parts = mutableListOf<MmsPart>()
            val count = uintvar().toInt()
            repeat(count) {
                if (!hasMore()) return parts
                val headersLen = uintvar().toInt()
                val dataLen = uintvar().toInt()
                val headersEnd = pos + headersLen
                val ct = contentType()
                var name = ct.name
                while (pos < headersEnd) {
                    val f = peek()
                    if (f >= 0x80) {
                        u8()
                        when (f) {
                            P_CONTENT_LOCATION -> {
                                val loc = textString()
                                if (name == null) name = loc
                            }
                            P_CONTENT_ID -> textString()
                            else -> skipValue()
                        }
                    } else {
                        textString(); skipValue()
                    }
                }
                pos = headersEnd
                val dataEnd = minOf(pos + dataLen, b.size)
                parts.add(MmsPart(ct.media, name, ct.charset, b.copyOfRange(pos, dataEnd)))
                pos = dataEnd
            }
            return parts
        }
    }
}
