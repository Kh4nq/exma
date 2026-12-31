package vn.exma.push

import android.Manifest
import android.app.PendingIntent
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import java.util.concurrent.atomic.AtomicInteger

/**
 * Receives FCM token rotations and push messages without logging sensitive
 * tokens or notification contents. Delivers directly to Dart when the app is
 * in foreground; otherwise posts a lockscreen-visible system notification.
 */
class ExmaFirebaseMessagingService : FirebaseMessagingService() {

    companion object {
        private val notificationIdSeq = AtomicInteger(1000)
    }

    override fun onNewToken(token: String) {
        val clean = token.trim()
        if (clean.isNotEmpty()) {
            ExmaPushEventBus.dispatchTokenRefresh(clean)
        }
    }

    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        val payload = linkedMapOf<String, String>()
        for (key in ExmaPushPlugin.SANITIZED_KEYS) {
            val raw = remoteMessage.data[key]?.trim()
            if (!raw.isNullOrEmpty()) {
                payload[key] = raw
            }
        }

        val notifTitle = remoteMessage.notification?.title?.trim()
        val notifBody = remoteMessage.notification?.body?.trim()
        if (payload["title"].isNullOrEmpty() && !notifTitle.isNullOrEmpty()) {
            payload["title"] = notifTitle
        }
        if (payload["body"].isNullOrEmpty() && !notifBody.isNullOrEmpty()) {
            payload["body"] = notifBody
        }
        if (payload.isEmpty()) return

        if (ExmaPushEventBus.dispatchForegroundMessage(payload)) {
            return
        }
        showSystemNotification(payload)
    }

    private fun showSystemNotification(payload: Map<String, String>) {
        ExmaPushPlugin.ensureNotificationChannel(this)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val granted = ContextCompat.checkSelfPermission(
                this,
                Manifest.permission.POST_NOTIFICATIONS,
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) return
        }

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(ExmaPushPlugin.EXTRA_FROM_PUSH, "1")
            putExtra(ExmaPushPlugin.EXTRA_PUSH_CONSUMED, false)
            for ((key, value) in payload) {
                putExtra(key, value)
            }
        } ?: return

        val notifId = payload["notification_id"]?.hashCode()
            ?: notificationIdSeq.incrementAndGet()
        val pendingIntentFlags = PendingIntent.FLAG_UPDATE_CURRENT or
            (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) PendingIntent.FLAG_IMMUTABLE else 0)
        val contentIntent = PendingIntent.getActivity(
            this,
            notifId,
            launchIntent,
            pendingIntentFlags,
        )

        val smallIcon = if (applicationInfo.icon != 0) {
            applicationInfo.icon
        } else {
            android.R.drawable.ic_dialog_info
        }
        val title = payload["title"]?.takeIf { it.isNotBlank() } ?: "ExMa"
        val body = payload["body"]?.takeIf { it.isNotBlank() } ?: "Bạn có thông báo mới."

        val notification = NotificationCompat.Builder(this, ExmaPushPlugin.NOTIFICATION_CHANNEL_ID)
            .setSmallIcon(smallIcon)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setAutoCancel(true)
            .setContentIntent(contentIntent)
            .build()

        try {
            NotificationManagerCompat.from(this).notify(notifId, notification)
        } catch (_: SecurityException) {
            // Permission may have been revoked between check and notify on Android 13+.
        }
    }
}
