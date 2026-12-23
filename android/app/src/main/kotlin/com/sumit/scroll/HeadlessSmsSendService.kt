package com.sumit.scroll

import android.app.Service
import android.content.Intent
import android.os.IBinder
import android.telephony.TelephonyManager
import java.util.concurrent.Executors

/**
 * Default SMS App Service for `android.intent.action.RESPOND_VIA_MESSAGE`
 * (quick-reply from incoming phone call screen without opening the UI).
 */
class HeadlessSmsSendService : Service() {
    private val executor = Executors.newSingleThreadExecutor()

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action != TelephonyManager.ACTION_RESPOND_VIA_MESSAGE) {
            stopSelf(startId)
            return START_NOT_STICKY
        }

        val appContext = applicationContext
        val uri = intent.data
        val body = intent.getStringExtra(Intent.EXTRA_TEXT)
            ?: intent.getStringExtra("sms_body")
            ?: ""
        val subIdExtra = intent.getIntExtra("subscription", -1)
        val subscriptionId = if (subIdExtra > 0) subIdExtra.toLong() else null
        val recipients = ComposeSmsActivity.parseRecipientsFromUri(uri)

        executor.execute {
            try {
                if (body.isNotBlank() && recipients.isNotEmpty()) {
                    for (recipient in recipients) {
                        SmsProviderHelper.sendSmsSync(
                            context = appContext,
                            address = recipient,
                            body = body,
                            subscriptionId = subscriptionId,
                        )
                    }
                }
            } finally {
                stopSelf(startId)
            }
        }
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        executor.shutdown()
        super.onDestroy()
    }
}
