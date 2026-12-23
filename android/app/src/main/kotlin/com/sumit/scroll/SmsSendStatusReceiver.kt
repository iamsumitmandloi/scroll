package com.sumit.scroll

import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/**
 * Receives SmsManager sent and delivery PendingIntent callbacks and updates
 * both the Android Telephony provider and Flutter via [SmsBridgeBus].
 */
class SmsSendStatusReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val messageId = intent.getLongExtra(EXTRA_MESSAGE_ID, 0L)
        val threadId = intent.getLongExtra(EXTRA_THREAD_ID, 0L)
        val partIndex = intent.getIntExtra(EXTRA_PART_INDEX, 0)
        val totalParts = intent.getIntExtra(EXTRA_TOTAL_PARTS, 1)
        val isOk = resultCode == Activity.RESULT_OK
        val pendingResult = goAsync()

        Thread {
            try {
                when (action) {
                    ACTION_SMS_SENT -> {
                        if (!isOk || partIndex >= totalParts - 1) {
                            SmsProviderHelper.updateSmsSendResult(
                                context = context.applicationContext,
                                messageId = messageId,
                                threadId = threadId,
                                success = isOk,
                                errorCode = resultCode,
                            )
                        }
                    }

                    ACTION_SMS_DELIVERED -> {
                        if (!isOk || partIndex >= totalParts - 1) {
                            SmsProviderHelper.updateSmsDeliveryResult(
                                context = context.applicationContext,
                                messageId = messageId,
                                threadId = threadId,
                                delivered = isOk,
                            )
                        }
                    }

                    ACTION_MMS_SENT -> {
                        SmsProviderHelper.updateMmsSendResult(
                            context = context.applicationContext,
                            exposedMessageId = messageId,
                            threadId = threadId,
                            success = isOk,
                            errorCode = resultCode,
                        )
                    }
                }
            } finally {
                pendingResult.finish()
            }
        }.start()
    }

    companion object {
        const val ACTION_SMS_SENT = "com.sumit.scroll.action.SMS_SENT"
        const val ACTION_SMS_DELIVERED = "com.sumit.scroll.action.SMS_DELIVERED"
        const val ACTION_MMS_SENT = "com.sumit.scroll.action.MMS_SENT"
        const val EXTRA_MESSAGE_ID = "extra_message_id"
        const val EXTRA_THREAD_ID = "extra_thread_id"
        const val EXTRA_PART_INDEX = "extra_part_index"
        const val EXTRA_TOTAL_PARTS = "extra_total_parts"
    }
}
