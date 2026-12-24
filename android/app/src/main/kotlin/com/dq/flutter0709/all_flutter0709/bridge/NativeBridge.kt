package com.dq.flutter0709.all_flutter0709.bridge

import android.app.Activity
import android.os.Build
import com.dq.flutter0709.all_flutter0709.MainActivity
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Android 侧原生 Bridge：注册 MethodChannel + EventChannel，处理 Flutter `call`。
 *
 * 通道名与 Dart [NativeChannels] 对齐：
 * - MethodChannel: com.dq.allflutter0709/bridge
 * - EventChannel:  com.dq.allflutter0709/events
 */
class NativeBridge private constructor(
    private val activity: Activity,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    private val methodChannel =
        MethodChannel(messenger, METHOD_CHANNEL_NAME)
    private val eventChannel =
        EventChannel(messenger, EVENT_CHANNEL_NAME)

    private var eventSink: EventChannel.EventSink? = null

    fun register() {
        methodChannel.setMethodCallHandler(this)
        eventChannel.setStreamHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            METHOD_CALL -> handleCall(call.arguments, result)
            else -> result.notImplemented()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
    }

    private fun handleCall(arguments: Any?, result: MethodChannel.Result) {
        val payload = arguments as? Map<*, *>
        if (payload == null) {
            result.error("bad_args", "call 参数必须是 Map", null)
            return
        }
        val api = payload["api"]?.toString()
        when (api) {
            API_PING -> result.success("pong")
            API_GET_DEVICE_INFO -> result.success(buildDeviceInfo())
            API_EMIT_DEMO -> {
                emitDemo()
                result.success(true)
            }
            API_SET_SYSTEM_BARS -> {
                val args = payload["args"] as? Map<*, *>
                val lightStatus = args?.get("lightStatusBars") == true
                val lightNavigation = args?.get("lightNavigationBars") == true
                val navigationColor =
                    (args?.get("navigationBarColor") as? Number)?.toInt()
                        ?: 0xFFFFFFFF.toInt()
                val windowBackground =
                    (args?.get("windowBackgroundColor") as? Number)?.toInt()
                        ?: 0xFFF2F2F2.toInt()
                (activity as? MainActivity)?.updateSystemBars(
                    lightStatus,
                    lightNavigation,
                    navigationColor,
                    windowBackground,
                )
                result.success(true)
            }
            API_SHOW_GETUI_ONLINE_NOTIFICATION -> {
                result.success(showGetuiOnlineNotification(payload["args"] as? Map<*, *>))
            }
            API_CONSUME_GETUI_LOCAL_NOTIFICATION_CLICK -> {
                result.success(GetuiOnlineNotification.consumePendingClick())
            }
            else -> result.error("unknown_api", "未知 api: $api", null)
        }
    }

    private fun buildDeviceInfo(): Map<String, Any?> {
        return mapOf(
            "platform" to "android",
            "manufacturer" to Build.MANUFACTURER,
            "model" to Build.MODEL,
            "sdkInt" to Build.VERSION.SDK_INT,
            "release" to Build.VERSION.RELEASE,
            "brand" to Build.BRAND,
            "activity" to activity.javaClass.simpleName,
        )
    }

    /** 用户点击本地通知后，通知 Flutter 来取点击参数。 */
    fun emitLocalNotificationClick() {
        if (!GetuiOnlineNotification.hasPendingClick()) {
            return
        }
        val event = mapOf(
            "v" to 1,
            "event" to EVENT_GETUI_LOCAL_NOTIFICATION_CLICK,
            "data" to emptyMap<String, String>(),
        )
        methodChannel.invokeMethod(METHOD_EMIT, event)
        eventSink?.success(event)
    }

    /** App 真正处于后台时，把个推在线透传展示为本地通知。 */
    private fun showGetuiOnlineNotification(arguments: Map<*, *>?): Boolean {
        val title = arguments?.get("title")?.toString().orEmpty()
        val body = arguments?.get("body")?.toString().orEmpty()
        val payload = arguments?.get("payload")?.toString().orEmpty()
        val taskId = arguments?.get("taskId")?.toString().orEmpty()
        val messageId = arguments?.get("messageId")?.toString().orEmpty()
        val soundEnabled = arguments?.get("soundEnabled") != false
        return GetuiOnlineNotification.show(
            context = activity.applicationContext,
            title = title,
            body = body,
            payload = payload,
            taskId = taskId,
            messageId = messageId,
            soundEnabled = soundEnabled,
        )
    }

    /**
     * 学习用：同一时刻走两条通道各推一条 demo.tick，方便对比。
     */
    private fun emitDemo() {
        val now = System.currentTimeMillis()
        methodChannel.invokeMethod(
            METHOD_EMIT,
            mapOf(
                "v" to 1,
                "event" to EVENT_DEMO_TICK,
                "data" to mapOf(
                    "via" to "method",
                    "ts" to now,
                    "platform" to "android",
                ),
            ),
        )
        eventSink?.success(
            mapOf(
                "v" to 1,
                "event" to EVENT_DEMO_TICK,
                "data" to mapOf(
                    "via" to "eventChannel",
                    "ts" to now,
                    "platform" to "android",
                ),
            ),
        )
    }

    companion object {
        const val METHOD_CHANNEL_NAME = "com.dq.allflutter0709/bridge"
        const val EVENT_CHANNEL_NAME = "com.dq.allflutter0709/events"

        private const val METHOD_CALL = "call"
        private const val METHOD_EMIT = "emit"

        private const val API_PING = "ping"
        private const val API_GET_DEVICE_INFO = "getDeviceInfo"
        private const val API_EMIT_DEMO = "emitDemo"
        private const val API_SET_SYSTEM_BARS = "setSystemBars"
        private const val API_SHOW_GETUI_ONLINE_NOTIFICATION =
            "showGetuiOnlineNotification"
        private const val API_CONSUME_GETUI_LOCAL_NOTIFICATION_CLICK =
            "consumeGetuiLocalNotificationClick"

        private const val EVENT_DEMO_TICK = "demo.tick"
        private const val EVENT_GETUI_LOCAL_NOTIFICATION_CLICK =
            "push.localNotificationClick"

        fun register(activity: Activity, messenger: BinaryMessenger): NativeBridge {
            GetuiOnlineNotification.captureClickIntent(activity.intent)
            return NativeBridge(activity, messenger).also { it.register() }
        }
    }
}
