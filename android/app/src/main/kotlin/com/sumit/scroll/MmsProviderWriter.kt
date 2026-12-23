package com.sumit.scroll

import android.app.PendingIntent
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Telephony
import androidx.core.content.FileProvider
import java.io.File

/**
 * Writes MMS rows (message, addresses, parts) into the Telephony provider,
 * the way AOSP Messaging's PduPersister does, so the system inbox and Scroll's
 * own thread view both see the content.
 */
object MmsProviderWriter {
    // PduHeaders address types.
    const val ADDR_FROM = 137
    const val ADDR_TO = 151
    const val ADDR_CC = 130

    // PduHeaders message types.
    const val M_TYPE_SEND_REQ = 128
    const val M_TYPE_NOTIFICATION_IND = 130
    const val M_TYPE_RETRIEVE_CONF = 132

    private const val CT_MULTIPART_RELATED = "application/vnd.wap.multipart.related"
    private const val CT_MULTIPART_MIXED = "application/vnd.wap.multipart.mixed"

    fun insertAddress(context: Context, mmsId: Long, address: String, type: Int) {
        val values = ContentValues().apply {
            put("msg_id", mmsId)
            put("address", address)
            put("type", type)
            put("charset", MmsPdu.CHARSET_UTF8)
        }
        try {
            context.contentResolver.insert(Uri.parse("content://mms/$mmsId/addr"), values)
        } catch (_: Throwable) {
        }
    }

    private fun deleteAddresses(context: Context, mmsId: Long) {
        try {
            context.contentResolver.delete(Uri.parse("content://mms/$mmsId/addr"), null, null)
        } catch (_: Throwable) {
        }
    }

    /** Inserts parts: text/SMIL go in the `text` column, binaries are streamed. */
    fun insertParts(context: Context, mmsId: Long, parts: List<MmsPart>) {
        val resolver = context.contentResolver
        val partsUri = Uri.parse("content://mms/$mmsId/part")
        for ((index, part) in parts.withIndex()) {
            val values = ContentValues().apply {
                put("mid", mmsId)
                put("seq", if (part.isSmil) -1 else 0)
                put("ct", part.contentType)
                put("cid", "<part$index>")
                part.name?.let {
                    put("name", it)
                    put("cl", it)
                }
                put("chset", part.charset ?: MmsPdu.CHARSET_UTF8)
                part.textOrNull()?.let { put("text", it) }
            }
            try {
                val partUri = resolver.insert(partsUri, values) ?: continue
                if (part.textOrNull() == null && part.data.isNotEmpty()) {
                    resolver.openOutputStream(partUri)?.use { it.write(part.data) }
                }
            } catch (_: Throwable) {
            }
        }
    }

    /** Fills in the From/To rows and parts of an outbox row we just inserted. */
    fun completeOutgoing(
        context: Context,
        mmsId: Long,
        recipients: List<String>,
        parts: List<MmsPart>,
    ) {
        if (mmsId <= 0L) return
        val values = ContentValues().apply {
            put(Telephony.Mms.MESSAGE_TYPE, M_TYPE_SEND_REQ)
            put(Telephony.Mms.CONTENT_TYPE, CT_MULTIPART_MIXED)
            put(Telephony.Mms.MMS_VERSION, 0x12)
            put(Telephony.Mms.TEXT_ONLY, if (parts.all { it.isText }) 1 else 0)
        }
        try {
            context.contentResolver.update(
                ContentUris.withAppendedId(Telephony.Mms.CONTENT_URI, mmsId),
                values,
                null,
                null,
            )
        } catch (_: Throwable) {
        }
        insertAddress(context, mmsId, "insert-address-token", ADDR_FROM)
        for (r in recipients) insertAddress(context, mmsId, r, ADDR_TO)
        insertParts(context, mmsId, parts)
    }

    /**
     * Inserts the "MMS waiting to download" row so the message is never lost,
     * even if the download fails. Returns the new MMS id or 0.
     */
    fun insertNotificationInd(
        context: Context,
        threadId: Long,
        n: MmsNotificationInd,
        sender: String,
        subId: Int?,
    ): Long {
        val nowSec = System.currentTimeMillis() / 1000L
        val values = ContentValues().apply {
            if (threadId > 0L) put(Telephony.Mms.THREAD_ID, threadId)
            put(Telephony.Mms.DATE, nowSec)
            put(Telephony.Mms.READ, 0)
            put(Telephony.Mms.SEEN, 0)
            put(Telephony.Mms.MESSAGE_BOX, Telephony.Mms.MESSAGE_BOX_INBOX)
            put(Telephony.Mms.MESSAGE_TYPE, M_TYPE_NOTIFICATION_IND)
            put(Telephony.Mms.MMS_VERSION, 0x12)
            n.transactionId?.let { put(Telephony.Mms.TRANSACTION_ID, it) }
            n.contentLocation?.let { put(Telephony.Mms.CONTENT_LOCATION, it) }
            n.messageSize?.let { put(Telephony.Mms.MESSAGE_SIZE, it) }
            n.expirySeconds?.let { put(Telephony.Mms.EXPIRY, it) }
            n.subject?.let {
                put(Telephony.Mms.SUBJECT, it)
                put(Telephony.Mms.SUBJECT_CHARSET, MmsPdu.CHARSET_UTF8)
            }
            if (subId != null && subId >= 0) put(Telephony.Mms.SUBSCRIPTION_ID, subId)
        }
        val uri = try {
            context.contentResolver.insert(Telephony.Mms.Inbox.CONTENT_URI, values)
        } catch (_: Throwable) {
            null
        } ?: return 0L
        val mmsId = try {
            ContentUris.parseId(uri)
        } catch (_: Throwable) {
            0L
        }
        if (mmsId > 0L) insertAddress(context, mmsId, sender, ADDR_FROM)
        return mmsId
    }

    /** Turns the notification row into the real message once downloaded. */
    fun completeDownload(context: Context, mmsId: Long, conf: MmsRetrieveConf) {
        val nowSec = System.currentTimeMillis() / 1000L
        val values = ContentValues().apply {
            put(Telephony.Mms.MESSAGE_TYPE, M_TYPE_RETRIEVE_CONF)
            put(Telephony.Mms.CONTENT_TYPE, conf.contentType ?: CT_MULTIPART_RELATED)
            put(Telephony.Mms.DATE, nowSec)
            conf.dateSeconds?.let { put(Telephony.Mms.DATE_SENT, it) }
            conf.messageId?.let { put(Telephony.Mms.MESSAGE_ID, it) }
            conf.subject?.let {
                put(Telephony.Mms.SUBJECT, it)
                put(Telephony.Mms.SUBJECT_CHARSET, MmsPdu.CHARSET_UTF8)
            }
            put(Telephony.Mms.TEXT_ONLY, if (conf.parts.all { it.isText || it.isSmil }) 1 else 0)
            putNull(Telephony.Mms.STATUS)
        }
        try {
            context.contentResolver.update(
                ContentUris.withAppendedId(Telephony.Mms.CONTENT_URI, mmsId),
                values,
                null,
                null,
            )
        } catch (_: Throwable) {
        }
        deleteAddresses(context, mmsId)
        conf.from?.let { insertAddress(context, mmsId, it, ADDR_FROM) }
        for (t in conf.to) insertAddress(context, mmsId, t, ADDR_TO)
        for (c in conf.cc) insertAddress(context, mmsId, c, ADDR_CC)
        insertParts(context, mmsId, conf.parts)
    }

    /**
     * Asks the platform MMS service to fetch the message into a cache file;
     * [MmsDownloadedReceiver] finishes the job. The platform MMS broker grants
     * the phone process write access to the FileProvider URI (not verified on
     * every OEM; needs a device test).
     */
    fun startDownload(
        context: Context,
        mmsId: Long,
        contentLocation: String,
        threadId: Long,
        sender: String,
        subId: Int?,
    ): Boolean {
        return try {
            val dir = File(context.cacheDir, "mms").apply { mkdirs() }
            val file = File(dir, "dl_$mmsId.pdu")
            if (file.exists()) file.delete()
            file.createNewFile()
            val uri = FileProvider.getUriForFile(
                context,
                "${context.packageName}.fileprovider",
                file,
            )
            val intent = Intent(context, MmsDownloadedReceiver::class.java).apply {
                action = MmsDownloadedReceiver.ACTION_MMS_DOWNLOADED
                putExtra(MmsDownloadedReceiver.EXTRA_MMS_ID, mmsId)
                putExtra(MmsDownloadedReceiver.EXTRA_FILE_PATH, file.absolutePath)
                putExtra(MmsDownloadedReceiver.EXTRA_THREAD_ID, threadId)
                putExtra(MmsDownloadedReceiver.EXTRA_SENDER, sender)
            }
            val mutableFlag =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) PendingIntent.FLAG_MUTABLE else 0
            val pending = PendingIntent.getBroadcast(
                context,
                (mmsId and 0xFFFFFFL).toInt(),
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or mutableFlag,
            )
            SmsProviderHelper.smsManagerFor(context, subId)
                .downloadMultimediaMessage(context, contentLocation, uri, null, pending)
            true
        } catch (_: Throwable) {
            false
        }
    }
}
