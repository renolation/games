package com.renolation.converter

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log

/**
 * Keeps the app running while a batch is converted and shows the progress. The work itself is
 * driven from Dart, so when the app is swiped away the batch ends with it.
 */
class ConversionService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopRequested?.invoke()
            return START_NOT_STICKY
        }
        val notification = notification(
            this,
            intent?.getStringExtra(EXTRA_TITLE).orEmpty(),
            intent?.getStringExtra(EXTRA_STOP).orEmpty(),
            0,
            intent?.getIntExtra(EXTRA_TOTAL, 0) ?: 0,
        )
        val type = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.VANILLA_ICE_CREAM) {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROCESSING
        } else {
            ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC
        }
        try {
            startForeground(NOTIFICATION, notification, type)
        } catch (e: Exception) {
            // Over the daily time limit, or no longer in front. The batch goes on while the app is open.
            Log.w(PhotoChannel.TAG, "no foreground service: $e")
            stopSelf()
            return START_NOT_STICKY
        }
        running = true
        if (stopWanted) {
            stopSelf()
            return START_NOT_STICKY
        }
        if (wakeLock == null) {
            wakeLock = getSystemService(PowerManager::class.java)
                .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "photo_converter:batch")
                .apply { acquire(WAKE_LIMIT_MS) }
        }
        return START_NOT_STICKY
    }

    /** Android 15 and later: the daily time for this kind of work is used up. */
    override fun onTimeout(startId: Int, fgsType: Int) {
        stopRequested?.invoke()
        stopSelf()
    }

    override fun onTaskRemoved(rootIntent: Intent?) = stopSelf()

    override fun onDestroy() {
        running = false
        wakeLock?.takeIf { it.isHeld }?.release()
        wakeLock = null
        super.onDestroy()
    }

    companion object {
        private const val CHANNEL = "conversion"
        private const val NOTIFICATION = 1
        private const val ACTION_STOP = "stop"
        private const val EXTRA_TITLE = "title"
        private const val EXTRA_STOP = "stop"
        private const val EXTRA_TOTAL = "total"
        private const val WAKE_LIMIT_MS = 6 * 60 * 60 * 1000L

        @Volatile
        private var running = false

        /** The batch was over before the service came up. Android closes an app that stops it too early. */
        @Volatile
        private var stopWanted = false

        /** Set while a Flutter engine is attached. */
        var stopRequested: (() -> Unit)? = null

        fun start(context: Context, title: String, channelName: String, stopLabel: String, total: Int): Boolean {
            context.getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel(CHANNEL, channelName, NotificationManager.IMPORTANCE_LOW),
            )
            val intent = Intent(context, ConversionService::class.java)
                .putExtra(EXTRA_TITLE, title).putExtra(EXTRA_STOP, stopLabel).putExtra(EXTRA_TOTAL, total)
            stopWanted = false
            return try {
                context.startForegroundService(intent)
                true
            } catch (e: IllegalStateException) {
                Log.w(PhotoChannel.TAG, "service not started: $e")
                false
            }
        }

        fun progress(context: Context, title: String, stopLabel: String, done: Int, total: Int) {
            if (!running) return
            context.getSystemService(NotificationManager::class.java)
                .notify(NOTIFICATION, notification(context, title, stopLabel, done, total))
        }

        fun stop(context: Context) {
            stopWanted = true
            if (running) context.stopService(Intent(context, ConversionService::class.java))
        }

        private fun notification(context: Context, title: String, stopLabel: String, done: Int, total: Int): Notification {
            val open = PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_IMMUTABLE,
            )
            val stop = PendingIntent.getService(
                context, 1,
                Intent(context, ConversionService::class.java).setAction(ACTION_STOP),
                PendingIntent.FLAG_IMMUTABLE,
            )
            return Notification.Builder(context, CHANNEL)
                .setSmallIcon(R.drawable.ic_notification)
                .setContentTitle(title)
                .setProgress(total, done, false)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(open)
                .setForegroundServiceBehavior31()
                .addAction(Notification.Action.Builder(null, stopLabel, stop).build())
                .build()
        }

        /** Shows the notification at once instead of after ten seconds. */
        private fun Notification.Builder.setForegroundServiceBehavior31() = apply {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                setForegroundServiceBehavior(Notification.FOREGROUND_SERVICE_IMMEDIATE)
            }
        }
    }
}
