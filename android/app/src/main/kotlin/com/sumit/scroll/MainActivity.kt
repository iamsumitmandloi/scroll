package com.sumit.scroll

import android.app.role.RoleManager
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.provider.Telephony
import androidx.core.app.ActivityCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

/**
 * Main FlutterActivity wiring Pigeon [SmsHostApi] and [SmsFlutterApi],
 * Default SMS role negotiation, runtime permissions, `content://sms`
 * observation, and external compose intents.
 */
class MainActivity : FlutterActivity(), SmsHostApi {
    private var flutterApi: SmsFlutterApi? = null
    private var smsContentObserver: SmsProviderHelper.SmsContentObserver? = null

    private var pendingRoleCallback: ((Result<Boolean>) -> Unit)? = null
    private var pendingPermissionCallback: ((Result<Boolean>) -> Unit)? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        ComposeSmsActivity.parseComposeIntent(intent)?.let { target ->
            SmsBridgeBus.setPendingComposeTarget(target)
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        ComposeSmsActivity.parseComposeIntent(intent)?.let { target ->
            SmsBridgeBus.dispatchComposeTarget(target)
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        SmsHostApi.setUp(messenger, this)
        val api = SmsFlutterApi(messenger)
        flutterApi = api
        SmsBridgeBus.attach(api)
        updateSmsObserverState()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        SmsHostApi.setUp(flutterEngine.dartExecutor.binaryMessenger, null)
        flutterApi?.let { SmsBridgeBus.detach(it) }
        flutterApi = null
        removeSmsObserver()
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onResume() {
        super.onResume()
        val isDefault = SmsBridgeBus.checkAndNotifyRoleChange(this)
        if (isDefault) {
            updateSmsObserverState()
        } else {
            removeSmsObserver()
        }
    }

    override fun onDestroy() {
        removeSmsObserver()
        pendingRoleCallback?.invoke(Result.success(isDefaultSmsApp()))
        pendingRoleCallback = null
        pendingPermissionCallback?.invoke(Result.success(hasSmsPermissions()))
        pendingPermissionCallback = null
        super.onDestroy()
    }

    // ---- SmsHostApi implementation ----

    override fun isDefaultSmsApp(): Boolean = SmsProviderHelper.isDefaultSmsApp(this)

    override fun hasSmsPermissions(): Boolean = SmsProviderHelper.hasSmsPermissions(this)

    override fun requestSmsRole(callback: (Result<Boolean>) -> Unit) {
        if (SmsProviderHelper.isDefaultSmsApp(this)) {
            SmsBridgeBus.notifyRoleChanged(true)
            updateSmsObserverState()
            if (SmsProviderHelper.missingRuntimePermissions(this).isNotEmpty()) {
                requestRuntimePermissionsInternal { _ ->
                    callback(Result.success(true))
                }
            } else {
                callback(Result.success(true))
            }
            return
        }

        pendingRoleCallback?.invoke(Result.success(false))
        pendingRoleCallback = callback

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val roleManager = getSystemService(RoleManager::class.java)
                if (roleManager != null && roleManager.isRoleAvailable(RoleManager.ROLE_SMS)) {
                    @Suppress("DEPRECATION")
                    startActivityForResult(
                        roleManager.createRequestRoleIntent(RoleManager.ROLE_SMS),
                        REQUEST_CODE_SMS_ROLE,
                    )
                    return
                }
            }
            val intent = Intent(Telephony.Sms.Intents.ACTION_CHANGE_DEFAULT).apply {
                putExtra(Telephony.Sms.Intents.EXTRA_PACKAGE_NAME, packageName)
            }
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQUEST_CODE_SMS_ROLE)
        } catch (_: Throwable) {
            val cb = pendingRoleCallback
            pendingRoleCallback = null
            cb?.invoke(Result.success(SmsProviderHelper.isDefaultSmsApp(this)))
        }
    }

    override fun requestSmsPermissions(callback: (Result<Boolean>) -> Unit) {
        requestRuntimePermissionsInternal(callback)
    }

    private fun requestRuntimePermissionsInternal(callback: (Result<Boolean>) -> Unit) {
        val missing = SmsProviderHelper.missingRuntimePermissions(this)
        if (missing.isEmpty()) {
            updateSmsObserverState()
            callback(Result.success(true))
            return
        }
        pendingPermissionCallback?.invoke(Result.success(false))
        pendingPermissionCallback = callback
        ActivityCompat.requestPermissions(this, missing, REQUEST_CODE_SMS_PERMISSIONS)
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != REQUEST_CODE_SMS_ROLE) return

        val isDefault = SmsProviderHelper.isDefaultSmsApp(this)
        SmsBridgeBus.notifyRoleChanged(isDefault)
        val callback = pendingRoleCallback
        pendingRoleCallback = null

        if (isDefault) {
            updateSmsObserverState()
            if (SmsProviderHelper.missingRuntimePermissions(this).isNotEmpty()) {
                requestRuntimePermissionsInternal { _ ->
                    callback?.invoke(Result.success(true))
                }
                return
            }
        } else {
            removeSmsObserver()
        }
        callback?.invoke(Result.success(isDefault))
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != REQUEST_CODE_SMS_PERMISSIONS) return

        updateSmsObserverState()
        val granted = SmsProviderHelper.hasSmsPermissions(this) ||
            (grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED })
        val callback = pendingPermissionCallback
        pendingPermissionCallback = null
        callback?.invoke(Result.success(granted))
    }

    override fun getSimSubscriptions(): List<SimCardDto> =
        SmsProviderHelper.getSimSubscriptions(applicationContext)

    override fun getThreads(page: Long, pageSize: Long): List<SmsThreadDto> =
        SmsProviderHelper.getThreads(applicationContext, page.toInt(), pageSize.toInt())

    override fun getMessages(threadId: Long, page: Long, pageSize: Long): List<SmsMessageDto> =
        SmsProviderHelper.getMessages(applicationContext, threadId, page.toInt(), pageSize.toInt())

    override fun sendSms(
        address: String,
        body: String,
        subscriptionId: Long?,
        callback: (Result<SendResultDto>) -> Unit,
    ) {
        SmsProviderHelper.sendSmsAsync(
            context = applicationContext,
            address = address,
            body = body,
            subscriptionId = subscriptionId,
            callback = callback,
        )
    }

    override fun sendMms(
        addresses: List<String>,
        body: String?,
        attachmentUris: List<String>,
        subscriptionId: Long?,
        callback: (Result<SendResultDto>) -> Unit,
    ) {
        SmsProviderHelper.sendMmsAsync(
            context = applicationContext,
            addresses = addresses,
            body = body,
            attachmentUris = attachmentUris,
            subscriptionId = subscriptionId,
            callback = callback,
        )
    }

    override fun markThreadRead(threadId: Long) {
        SmsProviderHelper.markThreadRead(applicationContext, threadId)
    }

    override fun deleteThread(threadId: Long) {
        SmsProviderHelper.deleteThread(applicationContext, threadId)
    }

    override fun deleteMessage(messageId: Long) {
        SmsProviderHelper.deleteMessage(applicationContext, messageId)
    }

    override fun queryForBackfill(
        sinceMs: Long,
        page: Long,
        pageSize: Long,
    ): List<SmsMessageDto> =
        SmsProviderHelper.queryForBackfill(
            context = applicationContext,
            sinceMs = sinceMs,
            page = page.toInt(),
            pageSize = pageSize.toInt(),
        )

    override fun consumePendingComposeTarget(): ComposeTargetDto? =
        SmsBridgeBus.consumePendingComposeTarget()

    private fun updateSmsObserverState() {
        val canObserve = SmsProviderHelper.isDefaultSmsApp(this) &&
            SmsProviderHelper.hasReadSmsPermission(this)
        if (!canObserve) {
            removeSmsObserver()
            return
        }
        if (smsContentObserver == null) {
            val observer = SmsProviderHelper.SmsContentObserver(applicationContext) {
                // Role check already verified inside SmsContentObserver; if role is lost it stops.
                if (!SmsProviderHelper.isDefaultSmsApp(applicationContext)) {
                    removeSmsObserver()
                }
            }
            contentResolver.registerContentObserver(
                Telephony.Sms.CONTENT_URI,
                true,
                observer,
            )
            smsContentObserver = observer
        }
    }

    private fun removeSmsObserver() {
        val observer = smsContentObserver ?: return
        try {
            contentResolver.unregisterContentObserver(observer)
        } catch (_: Throwable) {
        }
        smsContentObserver = null
    }

    companion object {
        const val EXTRA_THREAD_ID = "com.sumit.scroll.extra.THREAD_ID"
        const val EXTRA_ADDRESS = "com.sumit.scroll.extra.ADDRESS"
        private const val REQUEST_CODE_SMS_ROLE = 4101
        private const val REQUEST_CODE_SMS_PERMISSIONS = 4102
    }
}
