package com.sumit.scroll

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.provider.Telephony
import java.io.File

/**
 * Called by the platform MMS service when [MmsProviderWriter.startDownload]
 * finishes. Parses the downloaded `m-retrieve-conf`, saves it into the
 * provider, then notifies the user and Flutter with the real content.
 */
class MmsDownloadedReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != ACTION_MMS_DOWNLOADED) return
        val appContext = context.applicationContext
        val mmsId = intent.getLongExtra(EXTRA_MMS_ID, 0L)
        val path = intent.getStringExtra(EXTRA_FILE_PATH)
        val threadId = intent.getLongExtra(EXTRA_THREAD_ID, 0L)
        val fallbackSender = intent.getStringExtra(EXTRA_SENDER) ?: "MMS"
        val ok = resultCode == Activity.RESULT_OK
        val pendingResult = goAsync()

        Thread {
            try {
                val file = path?.let(::File)
                val conf = if (ok && file != null && file.exists()) {
                    MmsPdu.parseRetrieveConf(file.readBytes())
                } else {
                    null
                }
                file?.delete()

                if (conf == null || mmsId <= 0L) {
                    // Row stays as "not downloaded"; tell the user instead of
                    // silently dropping it.
                    SmsNotificationHelper.postIncomingMmsNotification(
                        context = appContext,
                        address = fallbackSender,
                        previewText = "Couldn't download a multimedia message",
                        threadId = threadId,
                    )
                    return@Thread
                }

                MmsProviderWriter.completeDownload(appContext, mmsId, conf)
                val sender = conf.from ?: fallbackSender
                val (text, attachments) = SmsProviderHelper.readMmsParts(appContext, mmsId)
                val preview = when {
                    text.isNotBlank() -> text
                    !conf.subject.isNullOrBlank() -> conf.subject
                    attachments.isNotEmpty() -> "Photo or attachment"
                    else -> "Multimedia message"
                }
                SmsNotificationHelper.postIncomingMmsNotification(
                    context = appContext,
                    address = sender,
                    previewText = preview,
                    threadId = threadId,
                )
                val nowMs = System.currentTimeMillis()
                SmsBridgeBus.notifySmsReceived(
                    SmsMessageDto(
                        id = -mmsId,
                        threadId = threadId,
                        address = sender,
                        contactName = SmsProviderHelper.lookupContactName(appContext, sender),
                        body = text,
                        timestampMs = nowMs,
                        isIncoming = true,
                        boxType = Telephony.Mms.MESSAGE_BOX_INBOX.toLong(),
                        status = SmsStatusDto.RECEIVED,
                        isRead = false,
                        subscriptionId = null,
                        isMms = true,
                        attachmentUris = attachments,
                        subject = conf.subject,
                        errorCode = null,
                    )
                )
            } finally {
                pendingResult.finish()
            }
        }.start()
    }

    companion object {
        const val ACTION_MMS_DOWNLOADED = "com.sumit.scroll.MMS_DOWNLOADED"
        const val EXTRA_MMS_ID = "mms_id"
        const val EXTRA_FILE_PATH = "file_path"
        const val EXTRA_THREAD_ID = "thread_id"
        const val EXTRA_SENDER = "sender"
    }
}
