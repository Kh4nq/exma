package vn.exma.push

import android.Manifest
import android.app.Activity
import android.app.Application
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.google.firebase.FirebaseApp
import com.google.firebase.messaging.FirebaseMessaging
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry

/**
 * Thread-safe bridge between [ExmaFirebaseMessagingService] background threads
 * and the active [ExmaPushPlugin] attached to the Flutter engine.
 */
object ExmaPushEventBus {
    private val lock = Any()
    private var activePlugin: ExmaPushPlugin? = null
    private var foregroundActive: Boolean = false

    fun register(plugin: ExmaPushPlugin, hasActivity: Boolean) {
        synchronized(lock) {
            activePlugin = plugin
            foregroundActive = hasActivity
        }
    }

    fun setForegroundActive(plugin: ExmaPushPlugin, active: Boolean) {
        synchronized(lock) {
            if (activePlugin === plugin) {
                foregroundActive = active
            }
        }
    }

    fun unregister(plugin: ExmaPushPlugin) {
        synchronized(lock) {
            if (activePlugin === plugin) {
                activePlugin = null
                foregroundActive = false
            }
        }
    }

    fun dispatchTokenRefresh(token: String) {
        val plugin = synchronized(lock) { activePlugin } ?: return
        plugin.emitTokenRefresh(token)
    }

    /**
     * Returns `true` when delivered directly to an active foreground Flutter UI,
     * or `false` when the app is backgrounded/terminated so the service posts a
     * local system notification.
     */
    fun dispatchForegroundMessage(payload: Map<String, String>): Boolean {
        val plugin = synchronized(lock) {
            if (foregroundActive) activePlugin else null
        } ?: return false
        plugin.emitForegroundMessage(payload)
        return true
    }
}

/**
 * Native Android FCM bridge for ExMa (`DP15B`) matching `ReceiptMlKitPlugin`'s
 * direct `MethodChannel` pattern so builds without `google-services.json` and
 * AGP 9.x / Gradle 9.x remain clean.
 */
class ExmaPushPlugin :
    FlutterPlugin,
    MethodChannel.MethodCallHandler,
    ActivityAware,
    PluginRegistry.NewIntentListener,
    PluginRegistry.RequestPermissionsResultListener {

    companion object {
        const val CHANNEL_NAME = "vn.exma/push_messaging"
        const val NOTIFICATION_CHANNEL_ID = "exma_notifications"
        const val NOTIFICATION_CHANNEL_NAME = "Thông báo ExMa"
        const val EXTRA_FROM_PUSH = "exma_from_push"
        internal const val EXTRA_PUSH_CONSUMED = "exma_push_consumed"
        private const val REQUEST_CODE_POST_NOTIFICATIONS = 24150

        val SANITIZED_KEYS = listOf(
            "notification_id",
            "recipient_user_id",
            "target_user_id",
            "user_id",
            "type",
            "event_type",
            "ref_type",
            "resource_type",
            "ref_id",
            "resource_id",
            "title",
            "body",
        )

        fun ensureNotificationChannel(context: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE)
                as? NotificationManager ?: return
            if (manager.getNotificationChannel(NOTIFICATION_CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                NOTIFICATION_CHANNEL_NAME,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }
            manager.createNotificationChannel(channel)
        }

        fun extractPushPayload(intent: Intent?): Map<String, String>? {
            val extras = intent?.extras ?: return null
            if (intent.getBooleanExtra(EXTRA_PUSH_CONSUMED, false)) return null

            val map = linkedMapOf<String, String>()
            for (key in SANITIZED_KEYS) {
                val raw = extras.getString(key)?.trim()
                if (!raw.isNullOrEmpty()) {
                    map[key] = raw
                }
            }
            val fromPush = extras.getString(EXTRA_FROM_PUSH) == "1"
            val hasRoutingKey =
                map.containsKey("type") ||
                    map.containsKey("event_type") ||
                    map.containsKey("ref_type") ||
                    map.containsKey("resource_type") ||
                    map.containsKey("notification_id")
            if (!fromPush && !hasRoutingKey) return null

            intent.putExtra(EXTRA_PUSH_CONSUMED, true)
            return map
        }

        fun isFirebaseAvailable(context: Context): Boolean =
            try {
                FirebaseApp.getApps(context).isNotEmpty() ||
                    FirebaseApp.initializeApp(context) != null
            } catch (_: Throwable) {
                false
            }
    }

    private val mainHandler = Handler(Looper.getMainLooper())
    private lateinit var applicationContext: Context
    private var channel: MethodChannel? = null
    private var activity: Activity? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var registeredApplication: Application? = null
    private var initialMessageConsumed: Boolean = false
    private var pendingInitialPayload: Map<String, String>? = null
    private val pendingPermissionResults = mutableListOf<MethodChannel.Result>()

    private val activityLifecycleCallbacks = object : Application.ActivityLifecycleCallbacks {
        override fun onActivityCreated(a: Activity, savedInstanceState: Bundle?) = Unit
        override fun onActivityStarted(a: Activity) = Unit

        override fun onActivityResumed(a: Activity) {
            if (a === activity) {
                ExmaPushEventBus.setForegroundActive(this@ExmaPushPlugin, active = true)
            }
        }

        override fun onActivityPaused(a: Activity) {
            if (a === activity) {
                ExmaPushEventBus.setForegroundActive(this@ExmaPushPlugin, active = false)
            }
        }

        override fun onActivityStopped(a: Activity) {
            if (a === activity) {
                ExmaPushEventBus.setForegroundActive(this@ExmaPushPlugin, active = false)
            }
        }

        override fun onActivitySaveInstanceState(a: Activity, outState: Bundle) = Unit

        override fun onActivityDestroyed(a: Activity) {
            if (a === activity) {
                ExmaPushEventBus.setForegroundActive(this@ExmaPushPlugin, active = false)
            }
        }
    }

    private fun unregisterLifecycleCallbacks() {
        registeredApplication?.unregisterActivityLifecycleCallbacks(activityLifecycleCallbacks)
        registeredApplication = null
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = binding.applicationContext
        initialMessageConsumed = false
        ensureNotificationChannel(applicationContext)
        channel = MethodChannel(binding.binaryMessenger, CHANNEL_NAME).apply {
            setMethodCallHandler(this@ExmaPushPlugin)
        }
        ExmaPushEventBus.register(this, hasActivity = activity?.hasWindowFocus() == true)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        unregisterLifecycleCallbacks()
        initialMessageConsumed = false
        pendingInitialPayload = null
        ExmaPushEventBus.unregister(this)
        channel?.setMethodCallHandler(null)
        channel = null
        completePendingPermissions(false)
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        bindActivity(binding)
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        bindActivity(binding)
    }

    override fun onDetachedFromActivity() {
        unbindActivity()
    }

    override fun onDetachedFromActivityForConfigChanges() {
        unbindActivity()
    }

    private fun bindActivity(binding: ActivityPluginBinding) {
        unregisterLifecycleCallbacks()
        activityBinding = binding
        activity = binding.activity
        val app = binding.activity.application
        app.registerActivityLifecycleCallbacks(activityLifecycleCallbacks)
        registeredApplication = app
        binding.addOnNewIntentListener(this)
        binding.addRequestPermissionsResultListener(this)
        ExmaPushEventBus.setForegroundActive(this, active = binding.activity.hasWindowFocus())
        if (!initialMessageConsumed && pendingInitialPayload == null) {
            pendingInitialPayload = extractPushPayload(binding.activity.intent)
        }
    }

    private fun unbindActivity() {
        unregisterLifecycleCallbacks()
        activityBinding?.removeOnNewIntentListener(this)
        activityBinding?.removeRequestPermissionsResultListener(this)
        activityBinding = null
        activity = null
        ExmaPushEventBus.setForegroundActive(this, active = false)
        completePendingPermissions(false)
    }

    override fun onNewIntent(intent: Intent): Boolean {
        val payload = extractPushPayload(intent) ?: return false
        mainHandler.post {
            if (!initialMessageConsumed) {
                pendingInitialPayload = payload
            } else {
                channel?.invokeMethod("onNotificationOpened", payload)
            }
        }
        return false
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isConfigured" -> {
                result.success(isFirebaseAvailable(applicationContext))
            }
            "hasPermission" -> result.success(
                isFirebaseAvailable(applicationContext) && hasNotificationPermission(),
            )
            "requestPermission" -> handleRequestPermission(result)
            "getToken" -> handleGetToken(result)
            "getInitialMessage" -> {
                initialMessageConsumed = true
                val payload = pendingInitialPayload
                pendingInitialPayload = null
                result.success(payload)
            }
            else -> result.notImplemented()
        }
    }

    private fun hasNotificationPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return NotificationManagerCompat.from(applicationContext).areNotificationsEnabled()
        }
        return ContextCompat.checkSelfPermission(
            applicationContext,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun handleRequestPermission(result: MethodChannel.Result) {
        if (!isFirebaseAvailable(applicationContext)) {
            result.success(false)
            return
        }
        ensureNotificationChannel(applicationContext)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            result.success(hasNotificationPermission())
            return
        }
        if (hasNotificationPermission()) {
            result.success(true)
            return
        }
        val hostActivity = activity
        if (hostActivity == null) {
            result.success(false)
            return
        }
        val shouldRequest = pendingPermissionResults.isEmpty()
        pendingPermissionResults.add(result)
        if (shouldRequest) {
            ActivityCompat.requestPermissions(
                hostActivity,
                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                REQUEST_CODE_POST_NOTIFICATIONS,
            )
        }
    }

    private fun handleGetToken(result: MethodChannel.Result) {
        if (!isFirebaseAvailable(applicationContext)) {
            result.success(null)
            return
        }
        try {
            FirebaseMessaging.getInstance().token.addOnCompleteListener { task ->
                mainHandler.post {
                    try {
                        val token = if (task.isSuccessful) task.result?.trim() else null
                        result.success(if (token.isNullOrEmpty()) null else token)
                    } catch (_: Throwable) {
                        // Engine may have detached while token IPC was in flight.
                    }
                }
            }
        } catch (_: Throwable) {
            result.success(null)
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != REQUEST_CODE_POST_NOTIFICATIONS) return false
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        completePendingPermissions(granted)
        return true
    }

    private fun completePendingPermissions(granted: Boolean) {
        if (pendingPermissionResults.isEmpty()) return
        val callbacks = pendingPermissionResults.toList()
        pendingPermissionResults.clear()
        mainHandler.post {
            for (cb in callbacks) {
                cb.success(granted)
            }
        }
    }

    internal fun emitTokenRefresh(token: String) {
        mainHandler.post {
            channel?.invokeMethod("onTokenRefresh", token)
        }
    }

    internal fun emitForegroundMessage(payload: Map<String, String>) {
        mainHandler.post {
            channel?.invokeMethod("onForegroundMessage", payload)
        }
    }
}
