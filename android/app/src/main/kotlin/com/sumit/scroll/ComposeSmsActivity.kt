package com.sumit.scroll

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle

/**
 * Default SMS App Activity handling external `SEND` / `SENDTO` intents for
 * `sms:`, `smsto:`, `mms:`, and `mmsto:` URIs and forwarding them to [MainActivity].
 */
class ComposeSmsActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        forwardToMainActivity(intent)
        finish()
    }

    override fun onNewIntent(intent: Intent?) {
        super.onNewIntent(intent)
        if (intent != null) {
            forwardToMainActivity(intent)
        }
        finish()
    }

    private fun forwardToMainActivity(sourceIntent: Intent?) {
        val target = parseComposeIntent(sourceIntent) ?: return
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_SINGLE_TOP or
                Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_HAS_COMPOSE_TARGET, true)
            putStringArrayListExtra(EXTRA_COMPOSE_ADDRESSES, ArrayList(target.addresses))
            putExtra(EXTRA_COMPOSE_BODY, target.body)
            putStringArrayListExtra(EXTRA_COMPOSE_ATTACHMENTS, ArrayList(target.attachmentUris))
            putExtra(EXTRA_COMPOSE_IS_MMS, target.isMms)
            target.subscriptionId?.let { putExtra(EXTRA_COMPOSE_SUB_ID, it) }
        }
        startActivity(launchIntent)
    }

    companion object {
        const val EXTRA_HAS_COMPOSE_TARGET = "com.sumit.scroll.extra.HAS_COMPOSE_TARGET"
        const val EXTRA_COMPOSE_ADDRESSES = "com.sumit.scroll.extra.COMPOSE_ADDRESSES"
        const val EXTRA_COMPOSE_BODY = "com.sumit.scroll.extra.COMPOSE_BODY"
        const val EXTRA_COMPOSE_ATTACHMENTS = "com.sumit.scroll.extra.COMPOSE_ATTACHMENTS"
        const val EXTRA_COMPOSE_IS_MMS = "com.sumit.scroll.extra.COMPOSE_IS_MMS"
        const val EXTRA_COMPOSE_SUB_ID = "com.sumit.scroll.extra.COMPOSE_SUB_ID"

        fun parseComposeIntent(intent: Intent?): ComposeTargetDto? {
            if (intent == null) return null

            if (intent.getBooleanExtra(EXTRA_HAS_COMPOSE_TARGET, false)) {
                val addresses = intent.getStringArrayListExtra(EXTRA_COMPOSE_ADDRESSES) ?: emptyList()
                val body = intent.getStringExtra(EXTRA_COMPOSE_BODY)
                val attachments = intent.getStringArrayListExtra(EXTRA_COMPOSE_ATTACHMENTS) ?: emptyList()
                val isMms = intent.getBooleanExtra(EXTRA_COMPOSE_IS_MMS, false)
                val subId = if (intent.hasExtra(EXTRA_COMPOSE_SUB_ID)) {
                    intent.getLongExtra(EXTRA_COMPOSE_SUB_ID, -1L).takeIf { it > 0L }
                } else {
                    null
                }
                return ComposeTargetDto(
                    addresses = addresses,
                    body = body,
                    attachmentUris = attachments,
                    subscriptionId = subId,
                    isMms = isMms,
                )
            }

            val action = intent.action
            if (action != Intent.ACTION_SEND && action != Intent.ACTION_SENDTO && action != Intent.ACTION_VIEW) {
                return null
            }

            val dataUri = intent.data
            val scheme = dataUri?.scheme?.lowercase()
            val validSmsScheme = scheme in setOf("sms", "smsto", "mms", "mmsto")
            if (action == Intent.ACTION_VIEW && !validSmsScheme) {
                return null
            }

            val addresses = mutableListOf<String>()
            addresses.addAll(parseRecipientsFromUri(dataUri))
            intent.getStringExtra("address")?.let { raw ->
                addresses.addAll(splitRecipients(raw))
            }
            intent.getStringExtra(Intent.EXTRA_PHONE_NUMBER)?.let { raw ->
                addresses.addAll(splitRecipients(raw))
            }

            var body = intent.getStringExtra("sms_body")
                ?: intent.getStringExtra(Intent.EXTRA_TEXT)
            if (body.isNullOrEmpty() && dataUri != null) {
                body = extractQueryParam(dataUri, "body")
            }

            val attachments = mutableListOf<String>()
            getStreamUri(intent)?.let { attachments.add(it.toString()) }
            getStreamUriList(intent).forEach { attachments.add(it.toString()) }

            val distinctAddresses = addresses.map { it.trim() }.filter { it.isNotEmpty() }.distinct()
            val isMms = scheme == "mms" || scheme == "mmsto" || attachments.isNotEmpty()

            if (distinctAddresses.isEmpty() && body.isNullOrEmpty() && attachments.isEmpty()) {
                return null
            }

            return ComposeTargetDto(
                addresses = distinctAddresses,
                body = body,
                attachmentUris = attachments.distinct(),
                subscriptionId = null,
                isMms = isMms,
            )
        }

        fun parseRecipientsFromUri(uri: Uri?): List<String> {
            if (uri == null) return emptyList()
            val ssp = uri.schemeSpecificPart ?: return emptyList()
            val rawRecipients = ssp.substringBefore('?')
            return splitRecipients(rawRecipients)
        }

        private fun splitRecipients(raw: String): List<String> {
            return raw.split(',', ';')
                .map { Uri.decode(it).trim() }
                .filter { it.isNotEmpty() }
        }

        private fun extractQueryParam(uri: Uri, key: String): String? {
            if (uri.isHierarchical) {
                return uri.getQueryParameter(key)
            }
            val ssp = uri.schemeSpecificPart ?: return null
            val queryPart = ssp.substringAfter('?', "")
            if (queryPart.isEmpty()) return null
            for (pair in queryPart.split('&')) {
                val eqIdx = pair.indexOf('=')
                if (eqIdx > 0) {
                    val k = Uri.decode(pair.substring(0, eqIdx))
                    if (k == key) {
                        return Uri.decode(pair.substring(eqIdx + 1))
                    }
                }
            }
            return null
        }

        @Suppress("DEPRECATION")
        private fun getStreamUri(intent: Intent): Uri? {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                intent.getParcelableExtra(Intent.EXTRA_STREAM)
            }
        }

        @Suppress("DEPRECATION")
        private fun getStreamUriList(intent: Intent): List<Uri> {
            return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java) ?: emptyList()
            } else {
                intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM) ?: emptyList()
            }
        }
    }
}
