package com.dq.flutter0709.all_flutter0709.bridge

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
import androidx.core.content.ContextCompat
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.ProcessLifecycleOwner
import com.dq.flutter0709.all_flutter0709.MainActivity
import com.dq.flutter0709.all_flutter0709.R

/**
 * 个推在线透传的本地通知：后台展示、点击回传。
 *
 * 透传不会自动进通知栏，App 在后台但仍在线时由这里补一条系统通知。
 */
object GetuiOnlineNotification {
    const val EXTRA_CLICK = "getui_online_notification_click"
    const val EXTRA_PAYLOAD = "payload"
    const val EXTRA_TASK_ID = "taskId"
    const val EXTRA_MESSAGE_ID = "messageId"
    const val EXTRA_TITLE = "title"
    const val EXTRA_BODY = "body"

    private const val CHANNEL_SOUND_ID = "chat_message"
    private const val CHANNEL_SILENT_ID = "chat_message_silent"
    private const val CHANNEL_SOUND_NAME = "聊天消息"
    private const val CHANNEL_SILENT_NAME = "聊天消息（静音）"

    @Volatile
    private var pendingClickMap: Map<String, String>? = null

    /** App 当前是否处于前台可交互状态。 */
    fun isAppInForeground(): Boolean {
        return ProcessLifecycleOwner.get()
            .lifecycle
            .currentState
            .isAtLeast(Lifecycle.State.RESUMED)
    }

    /**
     * 后台收到在线透传时展示本地通知。
     *
     * @return true 表示已经发出通知；前台、无权限或系统关闭通知时返回 false。
     */
    fun show(
        context: Context,
        title: String,
        body: String,
        payload: String,
        taskId: String,
        messageId: String,
        soundEnabled: Boolean,
    ): Boolean {
        if (isAppInForeground()) {
            return false
        }
        if (!canPostNotifications(context)) {
            return false
        }

        ensureChannels(context)

        val displayTitle = title.ifBlank { "新消息" }
        val displayBody = body.ifBlank { "发来一条消息" }
        val notificationId = notificationId(taskId, messageId)
        val channelId = if (soundEnabled) CHANNEL_SOUND_ID else CHANNEL_SILENT_ID

        val clickIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra(EXTRA_CLICK, true)
            putExtra(EXTRA_PAYLOAD, payload)
            putExtra(EXTRA_TASK_ID, taskId)
            putExtra(EXTRA_MESSAGE_ID, messageId)
            putExtra(EXTRA_TITLE, displayTitle)
            putExtra(EXTRA_BODY, displayBody)
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            notificationId,
            clickIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_notify)
            .setContentTitle(displayTitle)
            .setContentText(displayBody)
            .setStyle(NotificationCompat.BigTextStyle().bigText(displayBody))
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .setPriority(
                if (soundEnabled) {
                    NotificationCompat.PRIORITY_HIGH
                } else {
                    NotificationCompat.PRIORITY_DEFAULT
                },
            )
            .setCategory(NotificationCompat.CATEGORY_MESSAGE)
            .setSilent(!soundEnabled)
            .build()

        NotificationManagerCompat.from(context).notify(notificationId, notification)
        return true
    }

    /** 从启动 / 回前台 Intent 里取出点击参数，并清掉 extras，避免重复消费。 */
    fun captureClickIntent(intent: Intent?) {
        if (intent?.getBooleanExtra(EXTRA_CLICK, false) != true) {
            return
        }
        pendingClickMap = mapOf(
            EXTRA_PAYLOAD to intent.getStringExtra(EXTRA_PAYLOAD).orEmpty(),
            EXTRA_TASK_ID to intent.getStringExtra(EXTRA_TASK_ID).orEmpty(),
            EXTRA_MESSAGE_ID to intent.getStringExtra(EXTRA_MESSAGE_ID).orEmpty(),
            EXTRA_TITLE to intent.getStringExtra(EXTRA_TITLE).orEmpty(),
            EXTRA_BODY to intent.getStringExtra(EXTRA_BODY).orEmpty(),
        )
        intent.removeExtra(EXTRA_CLICK)
        intent.removeExtra(EXTRA_PAYLOAD)
        intent.removeExtra(EXTRA_TASK_ID)
        intent.removeExtra(EXTRA_MESSAGE_ID)
        intent.removeExtra(EXTRA_TITLE)
        intent.removeExtra(EXTRA_BODY)
    }

    /** 取出并清空待处理的通知点击；没有点击时返回 null。 */
    fun consumePendingClick(): Map<String, String>? {
        val clickMap = pendingClickMap
        pendingClickMap = null
        return clickMap
    }

    fun hasPendingClick(): Boolean = pendingClickMap != null

    private fun canPostNotifications(context: Context): Boolean {
        if (!NotificationManagerCompat.from(context).areNotificationsEnabled()) {
            return false
        }
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
            return true
        }
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.POST_NOTIFICATIONS,
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun ensureChannels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return
        }
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_SOUND_ID,
                CHANNEL_SOUND_NAME,
                NotificationManager.IMPORTANCE_HIGH,
            ).apply {
                description = "后台收到聊天消息时提醒"
                enableVibration(true)
            },
        )
        manager.createNotificationChannel(
            NotificationChannel(
                CHANNEL_SILENT_ID,
                CHANNEL_SILENT_NAME,
                NotificationManager.IMPORTANCE_DEFAULT,
            ).apply {
                description = "后台收到静音聊天消息时提醒"
                setSound(null, null)
                enableVibration(false)
            },
        )
    }

    private fun notificationId(taskId: String, messageId: String): Int {
        val raw = "$taskId-$messageId"
        if (raw == "-") {
            return (System.currentTimeMillis() % Int.MAX_VALUE).toInt()
        }
        return raw.hashCode() and Int.MAX_VALUE
    }
}
