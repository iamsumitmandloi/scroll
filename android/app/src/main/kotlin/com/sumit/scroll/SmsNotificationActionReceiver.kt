package com.sumit.scroll

import android.content.BroadcastReceiver
import android.content.ClipData
import android.content.ClipDescription
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PersistableBundle
import android.widget.Toast
import androidx.core.app.RemoteInput

/**
 * Handles SMS notification actions:
 * - [ACTION_INLINE_REPLY]: sends reply via [SmsProviderHelper.sendSmsSync] & marks thread read.
 * - [ACTION_MARK_READ]: marks thread read & dismisses notification.
 * - [ACTION_COPY_OTP]: copies OTP to clipboard (sensitive on API 33+), marks read, shows toast.
 */
class SmsNotificationActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val appContext = context.applicationContext
        val threadId = intent.getLongExtra(EXTRA_THREAD_ID, -1L)
        val notificationId = intent.getIntExtra(EXTRA_NOTIFICATION_ID, -1)

        when (action) {
            ACTION_INLINE_REPLY -> {
                val replyText = RemoteInput.getResultsFromIntent(intent)
                    ?.getCharSequence(KEY_TEXT_REPLY)
                    ?.toString()
                    ?.trim()
                val address = intent.getStringExtra(EXTRA_ADDRESS)
                val subId = if (intent.hasExtra(EXTRA_SUBSCRIPTION_ID)) {
                    intent.getIntExtra(EXTRA_SUBSCRIPTION_ID, -1).takeIf { it > 0 }?.toLong()
                } else {
                    null
                }
                if (replyText.isNullOrEmpty() || address.isNullOrBlank()) return

                val pendingResult = goAsync()
                Thread {
                    try {
                        val sendResult = SmsProviderHelper.sendSmsSync(
                            context = appContext,
                            address = address,
                            body = replyText,
                            subscriptionId = subId,
                        )
                        if (sendResult.success && threadId >= 0L) {
                            SmsProviderHelper.markThreadRead(appContext, threadId)
                        }
                        if (notificationId >= 0) {
                            SmsNotificationHelper.cancelNotificationById(appContext, notificationId)
                        }
                    } finally {
                        pendingResult.finish()
                    }
                }.start()
            }

            ACTION_MARK_READ -> {
                val pendingResult = goAsync()
                Thread {
                    try {
                        if (threadId >= 0L) {
                            SmsProviderHelper.markThreadRead(appContext, threadId)
                        } else if (notificationId >= 0) {
                            SmsNotificationHelper.cancelNotificationById(appContext, notificationId)
                        }
                    } finally {
                        pendingResult.finish()
                    }
                }.start()
            }

            ACTION_COPY_OTP -> {
                val otp = intent.getStringExtra(EXTRA_OTP_CODE)
                if (!otp.isNullOrBlank()) {
                    copyOtpToClipboard(appContext, otp)
                    Handler(Looper.getMainLooper()).post {
                        Toast.makeText(appContext, "Copied OTP $otp", Toast.LENGTH_SHORT).show()
                    }
                }
                val pendingResult = goAsync()
                Thread {
                    try {
                        if (threadId >= 0L) {
                            SmsProviderHelper.markThreadRead(appContext, threadId)
                        } else if (notificationId >= 0) {
                            SmsNotificationHelper.cancelNotificationById(appContext, notificationId)
                        }
                    } finally {
                        pendingResult.finish()
                    }
                }.start()
            }
        }
    }

    private fun copyOtpToClipboard(context: Context, otp: String) {
        val clipboard = context.getSystemService(ClipboardManager::class.java) ?: return
        val clip = ClipData.newPlainText("OTP Code", otp)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            clip.description.extras = PersistableBundle().apply {
                putBoolean(ClipDescription.EXTRA_IS_SENSITIVE, true)
            }
        }
        clipboard.setPrimaryClip(clip)
    }

    companion object {
        const val ACTION_INLINE_REPLY = "com.sumit.scroll.action.INLINE_REPLY"
        const val ACTION_MARK_READ = "com.sumit.scroll.action.MARK_READ"
        const val ACTION_COPY_OTP = "com.sumit.scroll.action.COPY_OTP"

        const val KEY_TEXT_REPLY = "key_text_reply"
        const val EXTRA_THREAD_ID = "extra_thread_id"
        const val EXTRA_ADDRESS = "extra_address"
        const val EXTRA_SUBSCRIPTION_ID = "extra_subscription_id"
        const val EXTRA_NOTIFICATION_ID = "extra_notification_id"
        const val EXTRA_OTP_CODE = "extra_otp_code"
    }
}
