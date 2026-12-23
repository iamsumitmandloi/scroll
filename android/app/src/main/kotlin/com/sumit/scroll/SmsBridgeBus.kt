package com.sumit.scroll

import android.content.Context
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch

/**
 * Process-wide bridge connecting Android BroadcastReceivers, Services, and
 * ContentObservers with the active FlutterEngine's [SmsFlutterApi].
 */
object SmsBridgeBus {
    private val lock = Any()
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)

    @Volatile
    private var flutterApi: SmsFlutterApi? = null

    @Volatile
    private var pendingComposeTarget: ComposeTargetDto? = null

    @Volatile
    private var lastKnownDefaultRole: Boolean? = null

    fun attach(api: SmsFlutterApi) {
        synchronized(lock) {
            flutterApi = api
        }
    }

    fun detach(api: SmsFlutterApi) {
        synchronized(lock) {
            if (flutterApi === api) {
                flutterApi = null
            }
        }
    }

    fun setPendingComposeTarget(target: ComposeTargetDto) {
        synchronized(lock) {
            pendingComposeTarget = target
        }
    }

    fun consumePendingComposeTarget(): ComposeTargetDto? {
        synchronized(lock) {
            val target = pendingComposeTarget
            pendingComposeTarget = null
            return target
        }
    }

    fun dispatchComposeTarget(target: ComposeTargetDto) {
        val api = flutterApi
        if (api == null) {
            setPendingComposeTarget(target)
            return
        }
        scope.launch {
            try {
                api.onComposeRequested(target)
            } catch (_: Throwable) {
                setPendingComposeTarget(target)
            }
        }
    }

    fun notifySmsReceived(message: SmsMessageDto) {
        val api = flutterApi ?: return
        scope.launch {
            try {
                api.onSmsReceived(message)
            } catch (_: Throwable) {
                // Engine may be detached or in background teardown.
            }
        }
    }

    fun notifySendStatus(event: SendStatusEvent) {
        val api = flutterApi ?: return
        scope.launch {
            try {
                api.onSendStatus(event)
            } catch (_: Throwable) {
                // Engine may be detached.
            }
        }
    }

    fun notifyRoleChanged(isDefault: Boolean) {
        lastKnownDefaultRole = isDefault
        val api = flutterApi ?: return
        scope.launch {
            try {
                api.onRoleChanged(isDefault)
            } catch (_: Throwable) {
                // Engine may be detached.
            }
        }
    }

    fun checkAndNotifyRoleChange(context: Context): Boolean {
        val current = SmsProviderHelper.isDefaultSmsApp(context)
        val previous = lastKnownDefaultRole
        lastKnownDefaultRole = current
        if (previous != null && previous != current) {
            notifyRoleChanged(current)
        }
        return current
    }
}
