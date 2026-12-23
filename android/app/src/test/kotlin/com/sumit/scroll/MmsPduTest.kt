package com.sumit.scroll

import java.io.ByteArrayOutputStream
import java.nio.charset.StandardCharsets
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/** Pure JVM tests: `./gradlew :app:testDebugUnitTest` (no device needed). */
class MmsPduTest {
    private fun ByteArrayOutputStream.text(s: String) {
        write(s.toByteArray(StandardCharsets.UTF_8)); write(0)
    }

    @Test
    fun parsesNotificationInd() {
        val out = ByteArrayOutputStream().apply {
            write(0x8C); write(0x82) // m-notification-ind
            write(0x98); text("TX123")
            write(0x8D); write(0x92)
            // From: len, address-present, "+919820112233/TYPE=PLMN"
            val addr = "+919820112233/TYPE=PLMN".toByteArray()
            write(0x89); write(addr.size + 2); write(0x80); write(addr); write(0)
            write(0x8A); write(0x80) // message class personal
            write(0x8E); write(0x02); write(0x30); write(0x39) // size 12345
            write(0x88); write(0x03); write(0x81); write(0x81); write(0x80 or 0x10) // expiry relative
            write(0x83); text("http://mms.carrier.example/abc?id=1")
        }.toByteArray()
        val n = MmsPdu.parseNotificationInd(out)
        assertEquals("TX123", n.transactionId)
        assertEquals("+919820112233", n.from)
        assertEquals("http://mms.carrier.example/abc?id=1", n.contentLocation)
        assertEquals(12345L, n.messageSize)
    }

    @Test
    fun sendReqRoundTripsUtf8TextAndImage() {
        val image = byteArrayOf(0xFF.toByte(), 0xD8.toByte(), 1, 2, 3, 0, 4)
        val text = "नमस्ते, ₹500 sent"
        val bytes = MmsPduHelper.encodeSendReq(
            addresses = listOf("+919820112233"),
            parts = listOf(
                MmsPart("text/plain", "text.txt", MmsPdu.CHARSET_UTF8, text.toByteArray()),
                MmsPart("image/jpeg", "pic.jpg", null, image),
            ),
            transactionId = "abc",
        )
        val conf = MmsPdu.parseRetrieveConf(bytes)
        assertNotNull(conf)
        conf!!
        assertNull(conf.from) // insert-address-token
        assertEquals(listOf("+919820112233"), conf.to)
        assertEquals(2, conf.parts.size)
        assertEquals("text/plain", conf.parts[0].contentType)
        assertEquals(MmsPdu.CHARSET_UTF8, conf.parts[0].charset)
        assertEquals(text, conf.parts[0].textOrNull())
        assertEquals("image/jpeg", conf.parts[1].contentType)
        assertEquals("pic.jpg", conf.parts[1].name)
        assertArrayEquals(image, conf.parts[1].data)
    }

    @Test
    fun parsesRetrieveConfWithRelatedMultipartAndSmil() {
        val smil = "<smil><body><par><img src=\"a.png\"/></par></body></smil>"
        val body = ByteArrayOutputStream().apply {
            write(0x03) // 3 parts (uintvar)
            fun part(ctHeader: ByteArray, extra: ByteArray, data: ByteArray) {
                val h = ctHeader + extra
                write(h.size); write(data.size); write(h); write(data)
            }
            part(
                "application/smil".toByteArray() + 0,
                byteArrayOf(0xC0.toByte()) + "\"<smil>".toByteArray() + 0,
                smil.toByteArray(),
            )
            part(byteArrayOf(0xA0.toByte()), byteArrayOf(0x8E.toByte()) + "a.png".toByteArray() + 0, byteArrayOf(9, 9))
            // text/plain general form with charset us-ascii (3)
            part(byteArrayOf(0x03, 0x83.toByte(), 0x81.toByte(), 0x83.toByte()), byteArrayOf(), "hi".toByteArray())
        }.toByteArray()
        val pdu = ByteArrayOutputStream().apply {
            write(0x8C); write(0x84) // m-retrieve-conf
            write(0x98); text("T1")
            write(0x8B); text("MSG-1")
            write(0x8D); write(0x92)
            val addr = "+14155550100/TYPE=PLMN".toByteArray()
            write(0x89); write(addr.size + 2); write(0x80); write(addr); write(0)
            write(0x97); text("+919820112233/TYPE=PLMN")
            // Subject: encoded-string with UTF-8 charset
            val subj = "Hello".toByteArray()
            write(0x96); write(subj.size + 2); write(0xEA); write(subj); write(0)
            write(0x85); write(0x04); write(0x67); write(0x00); write(0x00); write(0x00)
            // Content-Type: general form, multipart.related + start + type params
            val ct = ByteArrayOutputStream().apply {
                write(0xB3) // multipart.related
                write(0x8A); text("<smil>") // start
                write(0x89); text("application/smil") // type
            }.toByteArray()
            write(0x84); write(ct.size); write(ct)
            write(body)
        }.toByteArray()

        val conf = MmsPdu.parseRetrieveConf(pdu)!!
        assertEquals("+14155550100", conf.from)
        assertEquals(listOf("+919820112233"), conf.to)
        assertEquals("Hello", conf.subject)
        assertEquals("MSG-1", conf.messageId)
        assertEquals(0x67000000L, conf.dateSeconds)
        assertEquals("application/vnd.wap.multipart.related", conf.contentType)
        assertEquals(3, conf.parts.size)
        assertEquals(smil, conf.parts[0].textOrNull())
        assertEquals("image/png", conf.parts[1].contentType)
        assertEquals("a.png", conf.parts[1].name)
        assertEquals("hi", conf.parts[2].textOrNull())
        assertEquals(3, conf.parts[2].charset)
    }

    @Test
    fun garbageNeverThrows() {
        assertNull(MmsPdu.parseRetrieveConf(byteArrayOf(0x01, 0x02)))
        MmsPdu.parseNotificationInd(byteArrayOf(0x89.toByte(), 0x7F))
    }
}
