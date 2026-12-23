package com.sumit.scroll

import android.Manifest
import android.app.PendingIntent
import android.app.role.RoleManager
import android.content.ContentResolver
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.provider.ContactsContract
import android.provider.Telephony
import android.telephony.SmsManager
import android.telephony.SubscriptionInfo
import android.telephony.SubscriptionManager
import android.util.LruCache
import androidx.core.content.ContextCompat
import java.util.concurrent.Executors

/**
 * Telephony, ContactsContract, SubscriptionManager, and SmsManager helper.
 *
 * Includes role-loss guards so reading/writing `content://sms` stops cleanly
 * whenever Scroll no longer holds the Default SMS App role.
 */
object SmsProviderHelper {
    private val contactCache = LruCache<String, String>(512)
    private val executor = Executors.newSingleThreadExecutor()

    private const val NEGATIVE_CACHE_SENTINEL = "\u0000__NO_CONTACT__"

    fun requiredRuntimePermissions(): Array<String> {
        val list = mutableListOf(
            Manifest.permission.READ_SMS,
            Manifest.permission.SEND_SMS,
            Manifest.permission.RECEIVE_SMS,
            Manifest.permission.RECEIVE_MMS,
            Manifest.permission.RECEIVE_WAP_PUSH,
            Manifest.permission.READ_CONTACTS,
            Manifest.permission.READ_PHONE_STATE,
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            list.add(Manifest.permission.POST_NOTIFICATIONS)
        }
        return list.toTypedArray()
    }

    fun missingRuntimePermissions(context: Context): Array<String> {
        return requiredRuntimePermissions().filter { perm ->
            ContextCompat.checkSelfPermission(context, perm) != PackageManager.PERMISSION_GRANTED
        }.toTypedArray()
    }

    fun isDefaultSmsApp(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val roleManager = context.getSystemService(RoleManager::class.java)
            roleManager?.isRoleHeld(RoleManager.ROLE_SMS) == true
        } else {
            Telephony.Sms.getDefaultSmsPackage(context) == context.packageName
        }
    }

    fun hasSmsPermissions(context: Context): Boolean {
        val corePerms = listOf(
            Manifest.permission.READ_SMS,
            Manifest.permission.SEND_SMS,
            Manifest.permission.RECEIVE_SMS,
            Manifest.permission.READ_CONTACTS,
            Manifest.permission.READ_PHONE_STATE,
        )
        return corePerms.all { perm ->
            ContextCompat.checkSelfPermission(context, perm) == PackageManager.PERMISSION_GRANTED
        }
    }

    fun hasReadSmsPermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.READ_SMS) ==
            PackageManager.PERMISSION_GRANTED

    fun hasSendSmsPermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.SEND_SMS) ==
            PackageManager.PERMISSION_GRANTED

    fun hasReadContactsPermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.READ_CONTACTS) ==
            PackageManager.PERMISSION_GRANTED

    fun hasReadPhoneStatePermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(context, Manifest.permission.READ_PHONE_STATE) ==
            PackageManager.PERMISSION_GRANTED

    /**
     * Role-loss guard for Telephony reads: stops reading if Default SMS role is
     * missing when role is required or READ_SMS permission is revoked.
     */
    fun canReadTelephony(context: Context, requireDefaultRole: Boolean = true): Boolean {
        val isDefault = SmsBridgeBus.checkAndNotifyRoleChange(context)
        if (!hasReadSmsPermission(context)) return false
        return !requireDefaultRole || isDefault
    }

    /**
     * Role-loss guard for Telephony writes (`content://sms` mutations).
     */
    fun canWriteTelephony(context: Context): Boolean {
        val isDefault = SmsBridgeBus.checkAndNotifyRoleChange(context)
        return isDefault && hasReadSmsPermission(context)
    }

    fun lookupContactName(context: Context, address: String): String? {
        val trimmed = address.trim()
        if (trimmed.isEmpty()) return null
        contactCache.get(trimmed)?.let { cached ->
            return if (cached == NEGATIVE_CACHE_SENTINEL) null else cached
        }
        if (!hasReadContactsPermission(context) || trimmed.count { it.isDigit() } < 4) {
            return null
        }
        val resolved: String? = try {
            val lookupUri = Uri.withAppendedPath(
                ContactsContract.PhoneLookup.CONTENT_FILTER_URI,
                Uri.encode(trimmed),
            )
            context.contentResolver.query(
                lookupUri,
                arrayOf(ContactsContract.PhoneLookup.DISPLAY_NAME),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    cursor.getString(0)?.takeIf { it.isNotBlank() }
                } else {
                    null
                }
            }
        } catch (_: Throwable) {
            null
        }
        contactCache.put(trimmed, resolved ?: NEGATIVE_CACHE_SENTINEL)
        return resolved
    }

    fun getSimSubscriptions(context: Context): List<SimCardDto> {
        if (!hasReadPhoneStatePermission(context)) return emptyList()
        val subManager = context.getSystemService(SubscriptionManager::class.java)
            ?: return emptyList()
        val infos: List<SubscriptionInfo> = try {
            subManager.activeSubscriptionInfoList ?: emptyList()
        } catch (_: SecurityException) {
            emptyList()
        }
        val defaultSubId = SubscriptionManager.getDefaultSmsSubscriptionId()
        return infos.map { info ->
            val phoneNumber = resolveSimPhoneNumber(subManager, info)
            val display = info.displayName?.toString()?.takeIf { it.isNotBlank() }
                ?: info.carrierName?.toString()?.takeIf { it.isNotBlank() }
                ?: "SIM ${info.simSlotIndex + 1}"
            SimCardDto(
                subscriptionId = info.subscriptionId.toLong(),
                slotIndex = info.simSlotIndex.toLong(),
                displayName = display,
                carrierName = info.carrierName?.toString(),
                phoneNumber = phoneNumber,
                isDefault = info.subscriptionId == defaultSubId,
                colorTint = info.iconTint.toLong(),
            )
        }
    }

    private fun resolveSimPhoneNumber(
        subManager: SubscriptionManager,
        info: SubscriptionInfo,
    ): String? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                subManager.getPhoneNumber(info.subscriptionId).takeIf { it.isNotBlank() }
            } else {
                @Suppress("DEPRECATION")
                info.number?.takeIf { it.isNotBlank() }
            }
        } catch (_: SecurityException) {
            null
        }
    }

    fun getThreads(context: Context, page: Int, pageSize: Int): List<SmsThreadDto> {
        if (!canReadTelephony(context, requireDefaultRole = true)) {
            return emptyList()
        }
        val safePage = page.coerceAtLeast(0)
        val safeSize = pageSize.coerceIn(1, 200)
        val offset = safePage * safeSize

        return try {
            queryThreadsFromConversations(context, offset, safeSize)
        } catch (_: Throwable) {
            queryThreadsFallbackFromSms(context, offset, safeSize)
        }
    }

    private fun queryThreadsFromConversations(
        context: Context,
        offset: Int,
        limit: Int,
    ): List<SmsThreadDto> {
        val resolver = context.contentResolver
        val uri = Telephony.Threads.CONTENT_URI.buildUpon()
            .appendQueryParameter("simple", "true")
            .build()
        val projection = arrayOf("_id", "date", "message_count", "recipient_ids", "snippet")
        val canonicalAddresses = loadCanonicalAddresses(resolver)
        val results = mutableListOf<SmsThreadDto>()

        resolver.query(uri, projection, "message_count > 0", null, "date DESC")?.use { cursor ->
            if (!cursor.moveToPosition(offset)) return emptyList()
            val idIdx = cursor.getColumnIndex("_id")
            val dateIdx = cursor.getColumnIndex("date")
            val countIdx = cursor.getColumnIndex("message_count")
            val recipIdx = cursor.getColumnIndex("recipient_ids")
            val snippetIdx = cursor.getColumnIndex("snippet")

            var readRows = 0
            while (readRows < limit) {
                val threadId = if (idIdx >= 0) cursor.getLong(idIdx) else 0L
                val dateMs = if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L
                val messageCount = if (countIdx >= 0) cursor.getInt(countIdx) else 0
                val recipIdsRaw = if (recipIdx >= 0) cursor.getString(recipIdx).orEmpty() else ""
                val snippet = if (snippetIdx >= 0) cursor.getString(snippetIdx).orEmpty() else ""

                val addresses = recipIdsRaw
                    .trim()
                    .split(Regex("""\s+"""))
                    .filter { it.isNotEmpty() }
                    .mapNotNull { canonicalAddresses[it] }
                val primaryAddress = addresses.firstOrNull()
                    ?: queryFirstAddressForThread(resolver, threadId)
                    ?: "Unknown"
                val finalAddresses = if (addresses.isNotEmpty()) addresses else listOf(primaryAddress)
                val unreadCount = countUnreadForThread(resolver, threadId)
                val subId = queryLatestSubIdForThread(resolver, threadId)
                val hasMms = threadHasMms(resolver, threadId)
                val contactName = if (finalAddresses.size == 1) {
                    lookupContactName(context, primaryAddress)
                } else {
                    finalAddresses.mapNotNull { lookupContactName(context, it) }
                        .takeIf { it.isNotEmpty() }
                        ?.joinToString(", ")
                }

                results.add(
                    SmsThreadDto(
                        threadId = threadId,
                        address = primaryAddress,
                        addresses = finalAddresses,
                        contactName = contactName,
                        snippet = snippet,
                        lastMessageTimestampMs = dateMs,
                        unreadCount = unreadCount.toLong(),
                        messageCount = messageCount.toLong(),
                        subscriptionId = subId,
                        isMms = hasMms,
                    )
                )
                readRows++
                if (!cursor.moveToNext()) break
            }
        }
        return results
    }

    private fun queryThreadsFallbackFromSms(
        context: Context,
        offset: Int,
        limit: Int,
    ): List<SmsThreadDto> {
        val resolver = context.contentResolver
        val seenThreads = LinkedHashMap<Long, SmsThreadDto>()
        val unreadCounts = HashMap<Long, Int>()
        val totalCounts = HashMap<Long, Int>()
        val projection = arrayOf("thread_id", "address", "body", "date", "read", "sub_id")

        resolver.query(
            Telephony.Sms.CONTENT_URI,
            projection,
            null,
            null,
            "date DESC, _id DESC",
        )?.use { cursor ->
            val threadIdx = cursor.getColumnIndex("thread_id")
            val addrIdx = cursor.getColumnIndex("address")
            val bodyIdx = cursor.getColumnIndex("body")
            val dateIdx = cursor.getColumnIndex("date")
            val readIdx = cursor.getColumnIndex("read")
            val subIdx = cursor.getColumnIndex("sub_id")

            while (cursor.moveToNext()) {
                val threadId = if (threadIdx >= 0) cursor.getLong(threadIdx) else continue
                totalCounts[threadId] = (totalCounts[threadId] ?: 0) + 1
                val isRead = if (readIdx >= 0) cursor.getInt(readIdx) == 1 else true
                if (!isRead) {
                    unreadCounts[threadId] = (unreadCounts[threadId] ?: 0) + 1
                }
                if (!seenThreads.containsKey(threadId)) {
                    val address = if (addrIdx >= 0) cursor.getString(addrIdx) ?: "Unknown" else "Unknown"
                    val body = if (bodyIdx >= 0) cursor.getString(bodyIdx).orEmpty() else ""
                    val dateMs = if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L
                    val subId = if (subIdx >= 0 && !cursor.isNull(subIdx)) cursor.getLong(subIdx) else null
                    seenThreads[threadId] = SmsThreadDto(
                        threadId = threadId,
                        address = address,
                        addresses = listOf(address),
                        contactName = lookupContactName(context, address),
                        snippet = body,
                        lastMessageTimestampMs = dateMs,
                        unreadCount = 0,
                        messageCount = 0,
                        subscriptionId = subId,
                        isMms = false,
                    )
                }
            }
        }

        return seenThreads.values
            .drop(offset)
            .take(limit)
            .map { thread ->
                thread.copy(
                    unreadCount = (unreadCounts[thread.threadId] ?: 0).toLong(),
                    messageCount = (totalCounts[thread.threadId] ?: 0).toLong(),
                )
            }
    }

    private fun loadCanonicalAddresses(resolver: ContentResolver): Map<String, String> {
        val map = HashMap<String, String>()
        try {
            resolver.query(
                Uri.parse("content://mms-sms/canonical-addresses"),
                arrayOf("_id", "address"),
                null,
                null,
                null,
            )?.use { cursor ->
                val idIdx = cursor.getColumnIndex("_id")
                val addrIdx = cursor.getColumnIndex("address")
                while (cursor.moveToNext()) {
                    if (idIdx >= 0 && addrIdx >= 0) {
                        val id = cursor.getString(idIdx)
                        val addr = cursor.getString(addrIdx)
                        if (!id.isNullOrBlank() && !addr.isNullOrBlank()) {
                            map[id] = addr
                        }
                    }
                }
            }
        } catch (_: Throwable) {
            // Some OEM providers restrict canonical-addresses directly.
        }
        return map
    }

    private fun queryFirstAddressForThread(resolver: ContentResolver, threadId: Long): String? {
        return try {
            resolver.query(
                Telephony.Sms.CONTENT_URI,
                arrayOf("address"),
                "thread_id = ?",
                arrayOf(threadId.toString()),
                "date DESC",
            )?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0) else null
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun countUnreadForThread(resolver: ContentResolver, threadId: Long): Int {
        var count = 0
        try {
            resolver.query(
                Telephony.Sms.CONTENT_URI,
                arrayOf("_id"),
                "thread_id = ? AND read = 0",
                arrayOf(threadId.toString()),
                null,
            )?.use { cursor ->
                count += cursor.count
            }
        } catch (_: Throwable) {
        }
        try {
            resolver.query(
                Telephony.Mms.CONTENT_URI,
                arrayOf("_id"),
                "thread_id = ? AND read = 0",
                arrayOf(threadId.toString()),
                null,
            )?.use { cursor ->
                count += cursor.count
            }
        } catch (_: Throwable) {
        }
        return count
    }

    private fun queryLatestSubIdForThread(resolver: ContentResolver, threadId: Long): Long? {
        return try {
            resolver.query(
                Telephony.Sms.CONTENT_URI,
                arrayOf("sub_id"),
                "thread_id = ?",
                arrayOf(threadId.toString()),
                "date DESC",
            )?.use { cursor ->
                if (cursor.moveToFirst() && !cursor.isNull(0)) cursor.getLong(0) else null
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun threadHasMms(resolver: ContentResolver, threadId: Long): Boolean {
        return try {
            resolver.query(
                Telephony.Mms.CONTENT_URI,
                arrayOf("_id"),
                "thread_id = ?",
                arrayOf(threadId.toString()),
                null,
            )?.use { cursor ->
                cursor.count > 0
            } ?: false
        } catch (_: Throwable) {
            false
        }
    }

    fun getMessages(
        context: Context,
        threadId: Long,
        page: Int,
        pageSize: Int,
    ): List<SmsMessageDto> {
        if (!canReadTelephony(context, requireDefaultRole = true)) {
            return emptyList()
        }
        val safePage = page.coerceAtLeast(0)
        val safeSize = pageSize.coerceIn(1, 500)
        val offset = safePage * safeSize

        val smsItems = querySmsMessagesForThread(context, threadId, offset, safeSize)
        val mmsItems = if (safePage == 0) queryMmsMessagesForThread(context, threadId, safeSize) else emptyList()
        if (mmsItems.isEmpty()) return smsItems
        return (smsItems + mmsItems)
            .sortedByDescending { it.timestampMs }
            .take(safeSize)
    }

    private fun querySmsMessagesForThread(
        context: Context,
        threadId: Long,
        offset: Int,
        limit: Int,
    ): List<SmsMessageDto> {
        val resolver = context.contentResolver
        val projection = arrayOf(
            "_id",
            "thread_id",
            "address",
            "body",
            "date",
            "type",
            "status",
            "read",
            "sub_id",
            "error_code",
        )
        val results = mutableListOf<SmsMessageDto>()
        resolver.query(
            Telephony.Sms.CONTENT_URI,
            projection,
            "thread_id = ?",
            arrayOf(threadId.toString()),
            "date DESC, _id DESC",
        )?.use { cursor ->
            if (!cursor.moveToPosition(offset)) return emptyList()
            var readRows = 0
            while (readRows < limit) {
                results.add(cursorRowToSmsDto(context, cursor))
                readRows++
                if (!cursor.moveToNext()) break
            }
        }
        return results
    }

    private fun queryMmsMessagesForThread(
        context: Context,
        threadId: Long,
        limit: Int,
    ): List<SmsMessageDto> {
        val resolver = context.contentResolver
        val results = mutableListOf<SmsMessageDto>()
        try {
            resolver.query(
                Telephony.Mms.CONTENT_URI,
                arrayOf("_id", "thread_id", "date", "msg_box", "read", "sub_id", "sub", "m_type"),
                "thread_id = ?",
                arrayOf(threadId.toString()),
                "date DESC, _id DESC",
            )?.use { cursor ->
                val idIdx = cursor.getColumnIndex("_id")
                val dateIdx = cursor.getColumnIndex("date")
                val boxIdx = cursor.getColumnIndex("msg_box")
                val readIdx = cursor.getColumnIndex("read")
                val subIdx = cursor.getColumnIndex("sub_id")
                val subjIdx = cursor.getColumnIndex("sub")
                val mTypeIdx = cursor.getColumnIndex("m_type")

                var readRows = 0
                while (readRows < limit && cursor.moveToNext()) {
                    val mmsId = if (idIdx >= 0) cursor.getLong(idIdx) else continue
                    // MMS Telephony date column is stored in seconds.
                    val dateMs = (if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L) * 1000L
                    val msgBox = if (boxIdx >= 0) cursor.getInt(boxIdx) else Telephony.Mms.MESSAGE_BOX_INBOX
                    val isRead = if (readIdx >= 0) cursor.getInt(readIdx) == 1 else true
                    val subId = if (subIdx >= 0 && !cursor.isNull(subIdx)) cursor.getLong(subIdx) else null
                    val subject = if (subjIdx >= 0) cursor.getString(subjIdx) else null

                    val address = queryMmsAddress(resolver, mmsId, msgBox) ?: "MMS"
                    val (partsText, attachmentUris) = queryMmsParts(resolver, mmsId)
                    val mType = if (mTypeIdx >= 0) cursor.getInt(mTypeIdx) else 0
                    // m_type 130 = notification-ind: download hasn't finished.
                    val bodyText = if (partsText.isEmpty() && attachmentUris.isEmpty() && mType == 130) {
                        "Multimedia message (not downloaded yet)"
                    } else {
                        partsText
                    }
                    val isIncoming = msgBox == Telephony.Mms.MESSAGE_BOX_INBOX
                    val status = when (msgBox) {
                        Telephony.Mms.MESSAGE_BOX_INBOX -> SmsStatusDto.RECEIVED
                        Telephony.Mms.MESSAGE_BOX_OUTBOX -> SmsStatusDto.SENDING
                        Telephony.Mms.MESSAGE_BOX_FAILED -> SmsStatusDto.FAILED
                        else -> SmsStatusDto.SENT
                    }

                    results.add(
                        SmsMessageDto(
                            id = -mmsId, // Negative ID distinguishes MMS from SMS _id space cleanly
                            threadId = threadId,
                            address = address,
                            contactName = lookupContactName(context, address),
                            body = bodyText,
                            timestampMs = dateMs,
                            isIncoming = isIncoming,
                            boxType = msgBox.toLong(),
                            status = status,
                            isRead = isRead,
                            subscriptionId = subId,
                            isMms = true,
                            attachmentUris = attachmentUris,
                            subject = subject,
                            errorCode = null,
                        )
                    )
                    readRows++
                }
            }
        } catch (_: Throwable) {
        }
        return results
    }

    private fun queryMmsAddress(resolver: ContentResolver, mmsId: Long, msgBox: Int): String? {
        // PduHeaders.FROM = 137, PduHeaders.TO = 151
        val targetType = if (msgBox == Telephony.Mms.MESSAGE_BOX_INBOX) 137 else 151
        return try {
            resolver.query(
                Uri.parse("content://mms/$mmsId/addr"),
                arrayOf("address", "type"),
                "type = ?",
                arrayOf(targetType.toString()),
                null,
            )?.use { cursor ->
                while (cursor.moveToNext()) {
                    val addr = cursor.getString(0)
                    if (!addr.isNullOrBlank() && addr != "insert-address-token") {
                        return addr
                    }
                }
                null
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun queryMmsParts(resolver: ContentResolver, mmsId: Long): Pair<String, List<String>> {
        val textParts = mutableListOf<String>()
        val attachments = mutableListOf<String>()
        try {
            resolver.query(
                Uri.parse("content://mms/part"),
                arrayOf("_id", "ct", "text"),
                "mid = ?",
                arrayOf(mmsId.toString()),
                null,
            )?.use { cursor ->
                val idIdx = cursor.getColumnIndex("_id")
                val ctIdx = cursor.getColumnIndex("ct")
                val textIdx = cursor.getColumnIndex("text")
                while (cursor.moveToNext()) {
                    val partId = if (idIdx >= 0) cursor.getLong(idIdx) else continue
                    val ct = if (ctIdx >= 0) cursor.getString(ctIdx).orEmpty() else ""
                    if (ct == "text/plain") {
                        val txt = if (textIdx >= 0) cursor.getString(textIdx) else null
                        if (!txt.isNullOrEmpty()) textParts.add(txt)
                    } else if (ct != "application/smil" && ct.isNotEmpty()) {
                        attachments.add("content://mms/part/$partId")
                    }
                }
            }
        } catch (_: Throwable) {
        }
        return Pair(textParts.joinToString("\n"), attachments)
    }

    fun queryForBackfill(
        context: Context,
        sinceMs: Long,
        page: Int,
        pageSize: Int,
    ): List<SmsMessageDto> {
        if (!canReadTelephony(context, requireDefaultRole = true)) {
            return emptyList()
        }
        val safePage = page.coerceAtLeast(0)
        val safeSize = pageSize.coerceIn(1, 500)
        val offset = safePage * safeSize
        val resolver = context.contentResolver

        val projection = arrayOf(
            "_id",
            "thread_id",
            "address",
            "body",
            "date",
            "type",
            "status",
            "read",
            "sub_id",
            "error_code",
        )
        val selection = if (sinceMs > 0L) "date >= ?" else null
        val selectionArgs = if (sinceMs > 0L) arrayOf(sinceMs.toString()) else null
        val results = mutableListOf<SmsMessageDto>()

        resolver.query(
            Telephony.Sms.Inbox.CONTENT_URI,
            projection,
            selection,
            selectionArgs,
            "date DESC, _id DESC",
        )?.use { cursor ->
            if (!cursor.moveToPosition(offset)) return emptyList()
            var readRows = 0
            while (readRows < safeSize) {
                results.add(cursorRowToSmsDto(context, cursor))
                readRows++
                if (!cursor.moveToNext()) break
            }
        }
        return results
    }

    fun markThreadRead(context: Context, threadId: Long) {
        if (!canWriteTelephony(context)) return
        val values = ContentValues().apply {
            put("read", 1)
            put("seen", 1)
        }
        try {
            context.contentResolver.update(
                Telephony.Sms.CONTENT_URI,
                values,
                "thread_id = ? AND read = 0",
                arrayOf(threadId.toString()),
            )
            context.contentResolver.update(
                Telephony.Mms.CONTENT_URI,
                values,
                "thread_id = ? AND read = 0",
                arrayOf(threadId.toString()),
            )
        } catch (_: Throwable) {
        }
        SmsNotificationHelper.cancelThreadNotification(context, threadId)
    }

    fun deleteThread(context: Context, threadId: Long) {
        if (!canWriteTelephony(context)) return
        try {
            context.contentResolver.delete(
                Telephony.Sms.CONTENT_URI,
                "thread_id = ?",
                arrayOf(threadId.toString()),
            )
            context.contentResolver.delete(
                Telephony.Mms.CONTENT_URI,
                "thread_id = ?",
                arrayOf(threadId.toString()),
            )
        } catch (_: Throwable) {
        }
        SmsNotificationHelper.cancelThreadNotification(context, threadId)
    }

    fun deleteMessage(context: Context, messageId: Long) {
        if (!canWriteTelephony(context)) return
        try {
            if (messageId < 0L) {
                val mmsId = -messageId
                context.contentResolver.delete(
                    ContentUris.withAppendedId(Telephony.Mms.CONTENT_URI, mmsId),
                    null,
                    null,
                )
            } else {
                context.contentResolver.delete(
                    ContentUris.withAppendedId(Telephony.Sms.CONTENT_URI, messageId),
                    null,
                    null,
                )
            }
        } catch (_: Throwable) {
        }
    }

    fun insertIncomingSms(
        context: Context,
        address: String,
        body: String,
        timestampMs: Long,
        subscriptionId: Int?,
    ): SmsMessageDto? {
        if (!canWriteTelephony(context)) return null
        val threadId = try {
            Telephony.Threads.getOrCreateThreadId(context, address)
        } catch (_: Throwable) {
            0L
        }
        val values = ContentValues().apply {
            put(Telephony.Sms.ADDRESS, address)
            put(Telephony.Sms.BODY, body)
            put(Telephony.Sms.DATE, timestampMs)
            put(Telephony.Sms.DATE_SENT, timestampMs)
            put(Telephony.Sms.READ, 0)
            put(Telephony.Sms.SEEN, 0)
            put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_INBOX)
            if (threadId > 0L) {
                put(Telephony.Sms.THREAD_ID, threadId)
            }
            if (subscriptionId != null && subscriptionId > 0) {
                put(Telephony.Sms.SUBSCRIPTION_ID, subscriptionId)
            }
        }
        val insertedUri = try {
            context.contentResolver.insert(Telephony.Sms.Inbox.CONTENT_URI, values)
        } catch (_: Throwable) {
            null
        } ?: return null

        val insertedId = try {
            ContentUris.parseId(insertedUri)
        } catch (_: Throwable) {
            0L
        }
        val resolvedThreadId = queryThreadIdForSmsUri(context, insertedUri) ?: threadId
        return SmsMessageDto(
            id = insertedId,
            threadId = resolvedThreadId,
            address = address,
            contactName = lookupContactName(context, address),
            body = body,
            timestampMs = timestampMs,
            isIncoming = true,
            boxType = Telephony.Sms.MESSAGE_TYPE_INBOX.toLong(),
            status = SmsStatusDto.RECEIVED,
            isRead = false,
            subscriptionId = subscriptionId?.takeIf { it > 0 }?.toLong(),
            isMms = false,
            attachmentUris = emptyList(),
            subject = null,
            errorCode = null,
        )
    }

    fun sendSmsAsync(
        context: Context,
        address: String,
        body: String,
        subscriptionId: Long?,
        callback: (Result<SendResultDto>) -> Unit,
    ) {
        executor.execute {
            val result = sendSmsSync(context.applicationContext, address, body, subscriptionId)
            callback(Result.success(result))
        }
    }

    fun sendSmsSync(
        context: Context,
        address: String,
        body: String,
        subscriptionId: Long?,
    ): SendResultDto {
        if (!isDefaultSmsApp(context)) {
            SmsBridgeBus.notifyRoleChanged(false)
            return SendResultDto(
                success = false,
                errorMessage = "Scroll must be the default SMS app to send SMS.",
            )
        }
        if (!hasSendSmsPermission(context)) {
            return SendResultDto(
                success = false,
                errorMessage = "SEND_SMS permission is required.",
            )
        }
        val cleanAddress = address.trim()
        if (cleanAddress.isEmpty()) {
            return SendResultDto(
                success = false,
                errorMessage = "Recipient address cannot be empty.",
            )
        }

        val nowMs = System.currentTimeMillis()
        val resolvedSubId = subscriptionId?.toInt()?.takeIf { it > 0 }
        val threadId = try {
            Telephony.Threads.getOrCreateThreadId(context, cleanAddress)
        } catch (_: Throwable) {
            0L
        }

        val outboxValues = ContentValues().apply {
            put(Telephony.Sms.ADDRESS, cleanAddress)
            put(Telephony.Sms.BODY, body)
            put(Telephony.Sms.DATE, nowMs)
            put(Telephony.Sms.READ, 1)
            put(Telephony.Sms.SEEN, 1)
            put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_OUTBOX)
            put(Telephony.Sms.STATUS, Telephony.Sms.STATUS_PENDING)
            if (threadId > 0L) put(Telephony.Sms.THREAD_ID, threadId)
            if (resolvedSubId != null) put(Telephony.Sms.SUBSCRIPTION_ID, resolvedSubId)
        }
        val insertedUri = try {
            context.contentResolver.insert(Telephony.Sms.Outbox.CONTENT_URI, outboxValues)
        } catch (_: Throwable) {
            null
        }
        val messageId = insertedUri?.let {
            try {
                ContentUris.parseId(it)
            } catch (_: Throwable) {
                0L
            }
        } ?: nowMs
        val finalThreadId = insertedUri?.let { queryThreadIdForSmsUri(context, it) } ?: threadId

        SmsBridgeBus.notifySendStatus(
            SendStatusEvent(
                messageId = messageId,
                threadId = finalThreadId,
                status = SmsStatusDto.SENDING,
                timestampMs = nowMs,
            )
        )

        return try {
            val smsManager = resolveSmsManager(context, resolvedSubId)
            val parts = smsManager.divideMessage(body)
            val partCount = parts.size.coerceAtLeast(1)
            val sentIntents = ArrayList<PendingIntent>(partCount)
            val deliveredIntents = ArrayList<PendingIntent>(partCount)

            for (i in 0 until partCount) {
                val baseReqCode = ((messageId and 0xFFFFFFL).toInt() * 100) + i
                val sentIntent = Intent(context, SmsSendStatusReceiver::class.java).apply {
                    action = SmsSendStatusReceiver.ACTION_SMS_SENT
                    putExtra(SmsSendStatusReceiver.EXTRA_MESSAGE_ID, messageId)
                    putExtra(SmsSendStatusReceiver.EXTRA_THREAD_ID, finalThreadId)
                    putExtra(SmsSendStatusReceiver.EXTRA_PART_INDEX, i)
                    putExtra(SmsSendStatusReceiver.EXTRA_TOTAL_PARTS, partCount)
                }
                sentIntents.add(
                    PendingIntent.getBroadcast(
                        context,
                        baseReqCode,
                        sentIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                )

                val deliveredIntent = Intent(context, SmsSendStatusReceiver::class.java).apply {
                    action = SmsSendStatusReceiver.ACTION_SMS_DELIVERED
                    putExtra(SmsSendStatusReceiver.EXTRA_MESSAGE_ID, messageId)
                    putExtra(SmsSendStatusReceiver.EXTRA_THREAD_ID, finalThreadId)
                    putExtra(SmsSendStatusReceiver.EXTRA_PART_INDEX, i)
                    putExtra(SmsSendStatusReceiver.EXTRA_TOTAL_PARTS, partCount)
                }
                deliveredIntents.add(
                    PendingIntent.getBroadcast(
                        context,
                        baseReqCode + 50,
                        deliveredIntent,
                        PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                    )
                )
            }

            if (parts.size > 1) {
                smsManager.sendMultipartTextMessage(
                    cleanAddress,
                    null,
                    parts,
                    sentIntents,
                    deliveredIntents,
                )
            } else {
                smsManager.sendTextMessage(
                    cleanAddress,
                    null,
                    body,
                    sentIntents.first(),
                    deliveredIntents.first(),
                )
            }
            SendResultDto(
                success = true,
                messageId = messageId,
                threadId = finalThreadId,
            )
        } catch (t: Throwable) {
            markSmsFailedInTelephony(context, messageId, -1)
            SmsBridgeBus.notifySendStatus(
                SendStatusEvent(
                    messageId = messageId,
                    threadId = finalThreadId,
                    status = SmsStatusDto.FAILED,
                    timestampMs = System.currentTimeMillis(),
                    errorMessage = t.message,
                )
            )
            SendResultDto(
                success = false,
                messageId = messageId,
                threadId = finalThreadId,
                errorMessage = t.message ?: "Failed to dispatch SMS.",
            )
        }
    }

    fun sendMmsAsync(
        context: Context,
        addresses: List<String>,
        body: String?,
        attachmentUris: List<String>,
        subscriptionId: Long?,
        callback: (Result<SendResultDto>) -> Unit,
    ) {
        executor.execute {
            val result = sendMmsSync(
                context.applicationContext,
                addresses,
                body,
                attachmentUris,
                subscriptionId,
            )
            callback(Result.success(result))
        }
    }

    fun sendMmsSync(
        context: Context,
        addresses: List<String>,
        body: String?,
        attachmentUris: List<String>,
        subscriptionId: Long?,
    ): SendResultDto {
        if (!isDefaultSmsApp(context)) {
            SmsBridgeBus.notifyRoleChanged(false)
            return SendResultDto(
                success = false,
                errorMessage = "Scroll must be the default SMS app to send MMS.",
            )
        }
        if (!hasSendSmsPermission(context)) {
            return SendResultDto(
                success = false,
                errorMessage = "SEND_SMS permission is required to send MMS.",
            )
        }
        val cleanAddresses = addresses.map { it.trim() }.filter { it.isNotEmpty() }
        if (cleanAddresses.isEmpty()) {
            return SendResultDto(
                success = false,
                errorMessage = "At least one recipient is required for MMS.",
            )
        }
        val nowMs = System.currentTimeMillis()
        val resolvedSubId = subscriptionId?.toInt()?.takeIf { it > 0 }
        val threadId = try {
            Telephony.Threads.getOrCreateThreadId(context, cleanAddresses.toSet())
        } catch (_: Throwable) {
            0L
        }

        val mmsValues = ContentValues().apply {
            if (threadId > 0L) put(Telephony.Mms.THREAD_ID, threadId)
            put(Telephony.Mms.DATE, nowMs / 1000L)
            put(Telephony.Mms.READ, 1)
            put(Telephony.Mms.SEEN, 1)
            put(Telephony.Mms.MESSAGE_BOX, Telephony.Mms.MESSAGE_BOX_OUTBOX)
            if (resolvedSubId != null) put(Telephony.Mms.SUBSCRIPTION_ID, resolvedSubId)
        }
        val insertedUri = try {
            context.contentResolver.insert(Telephony.Mms.Outbox.CONTENT_URI, mmsValues)
        } catch (_: Throwable) {
            null
        }
        val rawMmsId = insertedUri?.let {
            try {
                ContentUris.parseId(it)
            } catch (_: Throwable) {
                0L
            }
        } ?: nowMs
        val exposedMessageId = -rawMmsId

        return try {
            val parts = MmsPduHelper.collectParts(context, body, attachmentUris)
            // Save addresses + parts on the outbox row so the sent bubble
            // shows its text and pictures (was an empty row before).
            if (insertedUri != null) {
                MmsProviderWriter.completeOutgoing(context, rawMmsId, cleanAddresses, parts)
            }
            val pduUri = MmsPduHelper.buildSendReqPduUri(
                context = context,
                addresses = cleanAddresses,
                parts = parts,
            )
            val smsManager = resolveSmsManager(context, resolvedSubId)
            val sentIntent = Intent(context, SmsSendStatusReceiver::class.java).apply {
                action = SmsSendStatusReceiver.ACTION_MMS_SENT
                putExtra(SmsSendStatusReceiver.EXTRA_MESSAGE_ID, exposedMessageId)
                putExtra(SmsSendStatusReceiver.EXTRA_THREAD_ID, threadId)
            }
            val sentPendingIntent = PendingIntent.getBroadcast(
                context,
                (rawMmsId and 0xFFFFFFL).toInt(),
                sentIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            SmsBridgeBus.notifySendStatus(
                SendStatusEvent(
                    messageId = exposedMessageId,
                    threadId = threadId,
                    status = SmsStatusDto.SENDING,
                    timestampMs = nowMs,
                )
            )
            smsManager.sendMultimediaMessage(
                context,
                pduUri,
                null,
                null,
                sentPendingIntent,
            )
            SendResultDto(
                success = true,
                messageId = exposedMessageId,
                threadId = threadId,
            )
        } catch (t: Throwable) {
            SmsBridgeBus.notifySendStatus(
                SendStatusEvent(
                    messageId = exposedMessageId,
                    threadId = threadId,
                    status = SmsStatusDto.FAILED,
                    timestampMs = System.currentTimeMillis(),
                    errorMessage = t.message,
                )
            )
            SendResultDto(
                success = false,
                messageId = exposedMessageId,
                threadId = threadId,
                errorMessage = t.message ?: "Failed to send MMS.",
            )
        }
    }

    fun updateSmsSendResult(
        context: Context,
        messageId: Long,
        threadId: Long,
        success: Boolean,
        errorCode: Int,
    ) {
        if (!canWriteTelephony(context)) return
        if (messageId > 0L) {
            val values = ContentValues().apply {
                if (success) {
                    put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_SENT)
                } else {
                    put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_FAILED)
                    put(Telephony.Sms.ERROR_CODE, errorCode)
                }
            }
            try {
                context.contentResolver.update(
                    ContentUris.withAppendedId(Telephony.Sms.CONTENT_URI, messageId),
                    values,
                    null,
                    null,
                )
            } catch (_: Throwable) {
            }
        }
        SmsBridgeBus.notifySendStatus(
            SendStatusEvent(
                messageId = messageId,
                threadId = threadId,
                status = if (success) SmsStatusDto.SENT else SmsStatusDto.FAILED,
                timestampMs = System.currentTimeMillis(),
                errorCode = if (success) null else errorCode.toLong(),
            )
        )
    }

    fun updateSmsDeliveryResult(
        context: Context,
        messageId: Long,
        threadId: Long,
        delivered: Boolean,
    ) {
        if (!canWriteTelephony(context)) return
        if (messageId > 0L) {
            val values = ContentValues().apply {
                put(
                    Telephony.Sms.STATUS,
                    if (delivered) Telephony.Sms.STATUS_COMPLETE else Telephony.Sms.STATUS_FAILED,
                )
            }
            try {
                context.contentResolver.update(
                    ContentUris.withAppendedId(Telephony.Sms.CONTENT_URI, messageId),
                    values,
                    null,
                    null,
                )
            } catch (_: Throwable) {
            }
        }
        SmsBridgeBus.notifySendStatus(
            SendStatusEvent(
                messageId = messageId,
                threadId = threadId,
                status = if (delivered) SmsStatusDto.DELIVERED else SmsStatusDto.FAILED,
                timestampMs = System.currentTimeMillis(),
            )
        )
    }

    fun updateMmsSendResult(
        context: Context,
        exposedMessageId: Long,
        threadId: Long,
        success: Boolean,
        errorCode: Int,
    ) {
        if (!canWriteTelephony(context)) return
        val mmsId = if (exposedMessageId < 0L) -exposedMessageId else exposedMessageId
        if (mmsId > 0L) {
            val values = ContentValues().apply {
                put(
                    Telephony.Mms.MESSAGE_BOX,
                    if (success) Telephony.Mms.MESSAGE_BOX_SENT else Telephony.Mms.MESSAGE_BOX_FAILED,
                )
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
        }
        SmsBridgeBus.notifySendStatus(
            SendStatusEvent(
                messageId = exposedMessageId,
                threadId = threadId,
                status = if (success) SmsStatusDto.SENT else SmsStatusDto.FAILED,
                timestampMs = System.currentTimeMillis(),
                errorCode = if (success) null else errorCode.toLong(),
            )
        )
    }

    private fun markSmsFailedInTelephony(context: Context, messageId: Long, errorCode: Int) {
        if (!canWriteTelephony(context) || messageId <= 0L) return
        val values = ContentValues().apply {
            put(Telephony.Sms.TYPE, Telephony.Sms.MESSAGE_TYPE_FAILED)
            put(Telephony.Sms.ERROR_CODE, errorCode)
        }
        try {
            context.contentResolver.update(
                ContentUris.withAppendedId(Telephony.Sms.CONTENT_URI, messageId),
                values,
                null,
                null,
            )
        } catch (_: Throwable) {
        }
    }

    /** SmsManager for a SIM (or the default one), for MMS download. */
    fun smsManagerFor(context: Context, subscriptionId: Int?): SmsManager =
        resolveSmsManager(context, subscriptionId)

    /** Text (joined) and attachment URIs of an MMS, read from the provider. */
    fun readMmsParts(context: Context, mmsId: Long): Pair<String, List<String>> =
        queryMmsParts(context.contentResolver, mmsId)

    private fun resolveSmsManager(context: Context, subscriptionId: Int?): SmsManager {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val base = context.getSystemService(SmsManager::class.java)
            if (subscriptionId != null && subscriptionId > 0) {
                base.createForSubscriptionId(subscriptionId)
            } else {
                base
            }
        } else {
            @Suppress("DEPRECATION")
            if (subscriptionId != null && subscriptionId > 0) {
                SmsManager.getSmsManagerForSubscriptionId(subscriptionId)
            } else {
                SmsManager.getDefault()
            }
        }
    }

    private fun queryThreadIdForSmsUri(context: Context, uri: Uri): Long? {
        return try {
            context.contentResolver.query(
                uri,
                arrayOf(Telephony.Sms.THREAD_ID),
                null,
                null,
                null,
            )?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getLong(0) else null
            }
        } catch (_: Throwable) {
            null
        }
    }

    private fun cursorRowToSmsDto(context: Context, cursor: android.database.Cursor): SmsMessageDto {
        val idIdx = cursor.getColumnIndex("_id")
        val threadIdx = cursor.getColumnIndex("thread_id")
        val addrIdx = cursor.getColumnIndex("address")
        val bodyIdx = cursor.getColumnIndex("body")
        val dateIdx = cursor.getColumnIndex("date")
        val typeIdx = cursor.getColumnIndex("type")
        val statusIdx = cursor.getColumnIndex("status")
        val readIdx = cursor.getColumnIndex("read")
        val subIdx = cursor.getColumnIndex("sub_id")
        val errIdx = cursor.getColumnIndex("error_code")

        val id = if (idIdx >= 0) cursor.getLong(idIdx) else 0L
        val threadId = if (threadIdx >= 0) cursor.getLong(threadIdx) else 0L
        val address = if (addrIdx >= 0) cursor.getString(addrIdx).orEmpty() else ""
        val body = if (bodyIdx >= 0) cursor.getString(bodyIdx).orEmpty() else ""
        val dateMs = if (dateIdx >= 0) cursor.getLong(dateIdx) else 0L
        val boxType = if (typeIdx >= 0) cursor.getInt(typeIdx) else Telephony.Sms.MESSAGE_TYPE_INBOX
        val rawStatus = if (statusIdx >= 0) cursor.getInt(statusIdx) else Telephony.Sms.STATUS_NONE
        val isRead = if (readIdx >= 0) cursor.getInt(readIdx) == 1 else true
        val subId = if (subIdx >= 0 && !cursor.isNull(subIdx)) cursor.getLong(subIdx) else null
        val errCode = if (errIdx >= 0 && !cursor.isNull(errIdx)) cursor.getInt(errIdx) else null

        val isIncoming = boxType == Telephony.Sms.MESSAGE_TYPE_INBOX
        val statusDto = when {
            isIncoming -> SmsStatusDto.RECEIVED
            boxType == Telephony.Sms.MESSAGE_TYPE_FAILED || rawStatus >= Telephony.Sms.STATUS_FAILED ->
                SmsStatusDto.FAILED
            boxType == Telephony.Sms.MESSAGE_TYPE_OUTBOX ||
                boxType == Telephony.Sms.MESSAGE_TYPE_QUEUED -> SmsStatusDto.SENDING
            rawStatus == Telephony.Sms.STATUS_COMPLETE -> SmsStatusDto.DELIVERED
            else -> SmsStatusDto.SENT
        }

        return SmsMessageDto(
            id = id,
            threadId = threadId,
            address = address,
            contactName = lookupContactName(context, address),
            body = body,
            timestampMs = dateMs,
            isIncoming = isIncoming,
            boxType = boxType.toLong(),
            status = statusDto,
            isRead = isRead,
            subscriptionId = subId,
            isMms = false,
            attachmentUris = emptyList(),
            subject = null,
            errorCode = errCode?.takeIf { it != 0 }?.toString(),
        )
    }

    /**
     * ContentObserver on `content://sms` that enforces role-loss checks and
     * surfaces external Telephony changes to Flutter.
     */
    class SmsContentObserver(
        private val appContext: Context,
        private val onObservedChange: () -> Unit,
    ) : ContentObserver(createBackgroundHandler()) {
        override fun onChange(selfChange: Boolean) {
            onChange(selfChange, null)
        }

        override fun onChange(selfChange: Boolean, uri: Uri?) {
            if (!canReadTelephony(appContext, requireDefaultRole = true)) {
                return
            }
            onObservedChange()
        }

        companion object {
            private fun createBackgroundHandler(): Handler {
                val thread = HandlerThread("ScrollSmsObserver").apply { start() }
                return Handler(thread.looper)
            }
        }
    }
}
