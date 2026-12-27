package com.hstream.app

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

/**
 * Uygulama arka plandayken süren indirmeler için ön plan hizmeti.
 *
 * Flutter tarafı indirme başlayınca hizmeti başlatır, tüm indirmeler bitince
 * durdurur. Bildirim "Downloads in progress" metniyle sürekli görünür ve
 * kısmi uyanma kilidi ekran kapalıyken de indirmenin sürmesini sağlar.
 *
 * Android 15+ (API 35) `dataSync` ön plan hizmetlerine 24 saatte toplam 6 saat
 * sınır koyar. Sınır dolunca sistem [onTimeout] çağırır; hizmet birkaç saniye
 * içinde kendini durdurmazsa sistem uygulamayı çökertir
 * (`RemoteServiceException: ... did not stop within its timeout`). Bu yüzden
 * [onTimeout] hizmeti hemen durdurur.
 */
class DownloadKeepAliveService : Service() {
    private var wakeLock: PowerManager.WakeLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        return try {
            val notification = buildNotification()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
            // Uyandırma kilidi yalnızca hizmet gerçekten ön planda başladıysa
            // alınır; başlamazsa gereksiz pil tüketimi olmaz.
            acquireWakeLock()
            START_NOT_STICKY
        } catch (_: Exception) {
            // Kota dolmuş, izin yok ya da hizmet başlatılamıyor: kendini
            // durdur; sistem uygulamayı çökertmesin.
            releaseWakeLock()
            stopSelf()
            START_NOT_STICKY
        }
    }

    /**
     * Android 15+ dataSync süre sınırı dolduğunda sistem çağırır. Birkaç
     * saniye içinde `stopSelf()` çağrılmazsa süreç çöker.
     */
    override fun onTimeout(startId: Int, fgsType: Int) {
        releaseWakeLock()
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Exception) {
            // Yok say.
        }
        stopSelf()
    }

    override fun onDestroy() {
        releaseWakeLock()
        try {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } catch (_: Exception) {
            // Yok say.
        }
        super.onDestroy()
    }

    private fun acquireWakeLock() {
        if (wakeLock != null) return
        try {
            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = pm.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "HStream:downloads",
            ).apply {
                setReferenceCounted(false)
                acquire(WAKE_LOCK_TIMEOUT_MS)
            }
        } catch (_: Exception) {
            wakeLock = null
        }
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) wakeLock?.release()
        } catch (_: Exception) {
            // Yok say.
        }
        wakeLock = null
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        try {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Downloads",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Download progress and completion"
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        } catch (_: Exception) {
            // Kanal oluşturulamazsa bildirim sessizce atlanır.
        }
    }

    private fun buildNotification(): Notification {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        val launch = packageManager.getLaunchIntentForPackage(packageName)
        if (launch != null) {
            val pending = PendingIntent.getActivity(
                this,
                NOTIFICATION_ID,
                launch,
                PendingIntent.FLAG_UPDATE_CURRENT or
                    (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        PendingIntent.FLAG_IMMUTABLE
                    } else {
                        0
                    }),
            )
            builder.setContentIntent(pending)
        }
        return builder
            .setContentTitle("HStream")
            .setContentText("Downloads in progress")
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "hstream_downloads"
        private const val NOTIFICATION_ID = 0x3F000001
        private const val WAKE_LOCK_TIMEOUT_MS = 6 * 60 * 60 * 1000L
    }
}
