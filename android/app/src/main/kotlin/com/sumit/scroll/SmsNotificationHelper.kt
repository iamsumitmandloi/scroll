package com.sumit.scroll

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.app.Person
import androidx.core.app.RemoteInput
import androidx.core.content.ContextCompat

/**
 * Handles immediate OTP extraction and grouped Android message notifications
 * with inline reply ([RemoteInput]), Mark Read, and 1-tap Copy OTP actions.
 * Never blocks on AI extraction.
 */
object SmsNotificationHelper {
    const val CHANNEL_ID = "scroll_sms_messages"
    private const val CHANNEL_NAME = "Messages"
    private const val GROUP_KEY = "com.sumit.scroll.SMS_GROUP"
    private const val SUMMARY_NOTIFICATION_ID = 10000

    private val otpExplicitPatterns = listOf(
        Regex(
            """(?i)(?:otp|one[- ]time\s+password|verification\s+code|security\s+code|passcode|auth\s+code|login\s+code)\s*(?:is|:|-|for\s+\w+\s+is)?\s*(\d{4,8})\b"""
        ),
        Regex(
            """(?i)\b(\d{4,8})\s*(?:is\s+(?:your|the)\s+(?:otp|one[- ]time\s+password|verification\s+code|security\s+code|passcode))"""
        ),
        Regex(
            """(?i)\b(?:use|enter)\s+(?:code\s+)?(\d{4,8})\b(?=.*(?:otp|verify|verification|login|confirm|password|authenticate))"""
        ),
    )

    fun extractOtp(body: String): String? {
        if (body.isBlank()) return null
        for (pattern in otpExplicitPatterns) {
            val match = pattern.find(body)
            val code = match?.groupValues?.getOrNull(1)
            if (!code.isNullOrBlank()) {
                return code
            }
        }
        return null
    }

    fun notificationIdForThread(threadId: Long): Int {
        val positive = (threadId and 0x7FFFFFFFL) % 100000L
        return (SUMMARY_NOTIFICATION_ID + 1 + positive).toInt()
    }

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        if (manager.getNotificationChannel(CHANNEL_ID) != null) return
        val channel = NotificationChannel(
            CHANNEL_ID,
            CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Incoming SMS and MMS notifications"
            enableVibration(true)
            setShowBadge(true)
        }
        manager.createNotificationChannel(channel)
    }

    fun postIncomingSmsNotification(
        context: Context,
        message: SmsMessageDto,
        otpCode: String? = extractOtp(message.body),
    ) {
        if (!canPostNotifications(context)) return
        ensureChannel(context)

        val notificationId = notificationIdForThread(message.threadId)
        val displayTitle = message.contactName?.takeIf { it.isNotBlank() } ?: message.address

        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(MainActivity.EXTRA_THREAD_ID, message.threadId)
            putExtra(MainActivity.EXTRA_ADDRESS, message.address)
        }
        val contentPendingIntent = PendingIntent.getActivity(
            context,
            notificationId,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val remoteInput = RemoteInput.Builder(SmsNotificationActionReceiver.KEY_TEXT_REPLY)
            .setLabel("Reply")
            .build()

        val replyIntent = Intent(context, SmsNotificationActionReceiver::class.java).apply {
            action = SmsNotificationActionReceiver.ACTION_INLINE_REPLY
            putExtra(SmsNotificationActionReceiver.EXTRA_THREAD_ID, message.threadId)
            putExtra(SmsNotificationActionReceiver.EXTRA_ADDRESS, message.address)
            putExtra(SmsNotificationActionReceiver.EXTRA_NOTIFICATION_ID, notificationId)
            message.subscriptionId?.let {
                putExtra(SmsNotificationActionReceiver.EXTRA_SUBSCRIPTION_ID, it.toInt())
            }
        }
        val replyPendingIntentFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        val replyPendingIntent = PendingIntent.getBroadcast(
            context,
            notificationId * 10 + 1,
            replyIntent,
            replyPendingIntentFlags,
        )
        val replyAction = NotificationCompat.Action.Builder(
            android.R.drawable.ic_menu_send,
            "Reply",
            replyPendingIntent,
        )
            .addRemoteInput(remoteInput)
            .setAllowGeneratedReplies(true)
            .build()

        val markReadIntent = Intent(context, SmsNotificationActionReceiver::class.java).apply {
            action = SmsNotificationActionReceiver.ACTION_MARK_READ
            putExtra(SmsNotificationActionReceiver.EXTRA_THREAD_ID, message.threadId)
            putExtra(SmsNotificationActionReceiver.EXTRA_NOTIFICATION_ID, notificationId)
        }
        val markReadPendingIntent = PendingIntent.getBroadcast(
            context,
            notificationId * 10 + 2,
            markReadIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val markReadAction = NotificationCompat.Action.Builder(
            android.R.drawable.ic_menu_view,
            "Mark read",
            markReadPendingIntent,
        ).build()

        val selfPerson = Person.Builder().setName("You").build()
        val senderPerson = Person.Builder().setName(displayTitle).build()
        val style = NotificationCompat.MessagingStyle(selfPerson)
            .setConversationTitle(displayTitle)
            .addMessage(message.body, message.timestampMs, senderPerson)

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.sym_action_chat)
            .setContentTitle(displayTitle)
            .setContentText(message.body)
            .setStyle(style)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setGroup(GROUP_KEY)
            .setContentIntent(contentPendingIntent)
            .addAction(replyAction)
            .addAction(markReadAction)

        if (!otpCode.isNullOrBlank()) {
            val copyOtpIntent = Intent(context, SmsNotificationActionReceiver::class.java).apply {
                action = SmsNotificationActionReceiver.ACTION_COPY_OTP
                putExtra(SmsNotificationActionReceiver.EXTRA_OTP_CODE, otpCode)
                putExtra(SmsNotificationActionReceiver.EXTRA_THREAD_ID, message.threadId)
                putExtra(SmsNotificationActionReceiver.EXTRA_NOTIFICATION_ID, notificationId)
            }
            val copyOtpPendingIntent = PendingIntent.getBroadcast(
                context,
                notificationId * 10 + 3,
                copyOtpIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            builder.addAction(
                NotificationCompat.Action.Builder(
                    android.R.drawable.ic_menu_edit,
                    "Copy OTP ($otpCode)",
                    copyOtpPendingIntent,
                ).build()
            )
        }

        try {
            val nm = NotificationManagerCompat.from(context)
            nm.notify(notificationId, builder.build())
            postGroupSummary(context, nm, displayTitle, message.body)
        } catch (_: SecurityException) {
            // Permission revoked concurrently.
        }
    }

    fun postIncomingMmsNotification(
        context: Context,
        address: String,
        previewText: String,
        threadId: Long,
    ) {
        if (!canPostNotifications(context)) return
        ensureChannel(context)

        val notificationId = notificationIdForThread(threadId)
        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(MainActivity.EXTRA_THREAD_ID, threadId)
            putExtra(MainActivity.EXTRA_ADDRESS, address)
        }
        val contentPendingIntent = PendingIntent.getActivity(
            context,
            notificationId,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.sym_action_chat)
            .setContentTitle(address)
            .setContentText(previewText)
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setGroup(GROUP_KEY)
            .setContentIntent(contentPendingIntent)

        try {
            val nm = NotificationManagerCompat.from(context)
            nm.notify(notificationId, builder.build())
            postGroupSummary(context, nm, address, previewText)
        } catch (_: SecurityException) {
            // Permission revoked concurrently.
        }
    }

    fun cancelThreadNotification(context: Context, threadId: Long) {
        val nm = NotificationManagerCompat.from(context)
        nm.cancel(notificationIdForThread(threadId))
        cancelSummaryIfNoChildren(context, nm)
    }

    fun cancelNotificationById(context: Context, notificationId: Int) {
        val nm = NotificationManagerCompat.from(context)
        nm.cancel(notificationId)
        cancelSummaryIfNoChildren(context, nm)
    }

    private fun postGroupSummary(
        context: Context,
        nm: NotificationManagerCompat,
        sender: String,
        preview: String,
    ) {
        val openAppIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val summaryPendingIntent = PendingIntent.getActivity(
            context,
            SUMMARY_NOTIFICATION_ID,
            openAppIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val summary = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(android.R.drawable.sym_action_chat)
            .setContentTitle("Messages")
            .setContentText("$sender: $preview")
            .setStyle(
                NotificationCompat.InboxStyle()
                    .addLine("$sender: $preview")
                    .setSummaryText("Scroll Messages")
            )
            .setGroup(GROUP_KEY)
            .setGroupSummary(true)
            .setAutoCancel(true)
            .setSilent(true)
            .setContentIntent(summaryPendingIntent)
            .build()
        nm.notify(SUMMARY_NOTIFICATION_ID, summary)
    }

    private fun cancelSummaryIfNoChildren(context: Context, nm: NotificationManagerCompat) {
        val sysNm = context.getSystemService(NotificationManager::class.java) ?: return
        val hasChild = sysNm.activeNotifications.any { sbn ->
            sbn.id != SUMMARY_NOTIFICATION_ID && sbn.notification.group == GROUP_KEY
        }
        if (!hasChild) {
            nm.cancel(SUMMARY_NOTIFICATION_ID)
        }
    }

    private fun canPostNotifications(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return NotificationManagerCompat.from(context).areNotificationsEnabled()
        }
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
    }
}
