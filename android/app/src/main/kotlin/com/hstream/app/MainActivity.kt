package com.hstream.app

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PictureInPictureParams
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.media.AudioManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.util.Rational
import android.view.WindowManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors
import kotlin.math.roundToInt

/**
 * HStream ana etkinliği.
 *
 * Yerel köprüler:
 * - `hstream/pip`: resim içinde resim desteği, PiP'ye girme ve otomatik PiP.
 * - `hstream/pipEvents`: PiP modu değişiklikleri.
 * - `hstream/updater`: APK kurulum izni, ayarlar ve imza/özet doğrulamalı kurulum.
 * - `hstream/notifications`: indirme bildirimleri ve izin isteği.
 */
class MainActivity : FlutterActivity() {
    private var pipEvents: EventChannel.EventSink? = null
    private var autoEnterPip = false
    private var pipAspect = 16.0 / 9.0
    private var pendingNotificationPermission: MethodChannel.Result? = null

    /// Dart tarafı arka planda indirme sürmesini istiyor mu?
    private var downloadsKeepAliveWanted = false

    /// Etkinlik görünür durumda mı? Ön plan hizmeti yalnızca uygulama arka
    /// plana geçince başlatılır; böylece Android 15+ dataSync süre kotası
    /// uygulama açıkken boşa harcanmaz.
    private var activityResumed = false

    /// APK özeti gibi ağır dosya işleri ana iş parçacığını kilitlememeli.
    private val ioExecutor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    companion object {
        private const val DOWNLOAD_CHANNEL_ID = "hstream_downloads"
        private const val NOTIFICATION_PERMISSION_REQUEST = 9001
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        // Cihaz biçimi: TV'de geniş yan menü ve kumanda odağı açılır.
        MethodChannel(messenger, "hstream/device").setMethodCallHandler { call, result ->
            when (call.method) {
                "isTv" -> {
                    val pm = packageManager
                    val tv = pm.hasSystemFeature(android.content.pm.PackageManager.FEATURE_TELEVISION) ||
                        pm.hasSystemFeature(android.content.pm.PackageManager.FEATURE_LEANBACK) ||
                        pm.hasSystemFeature("android.software.leanback")
                    result.success(tv)
                }
                "setBrightness" -> {
                    val value = call.argument<Double>("value")
                    val attrs = window.attributes
                    attrs.screenBrightness = value?.toFloat()?.coerceIn(0.01f, 1f)
                        ?: WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                    window.attributes = attrs
                    result.success(null)
                }
                "getVolume" -> {
                    try {
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        val current = am.getStreamVolume(AudioManager.STREAM_MUSIC)
                        result.success(if (max > 0) current.toDouble() / max else 0.5)
                    } catch (_: Exception) {
                        result.success(0.5)
                    }
                }
                "setVolume" -> {
                    val value = (call.argument<Double>("value") ?: 0.5).coerceIn(0.0, 1.0)
                    try {
                        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                        val max = am.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
                        val target = (value * max).roundToInt().coerceIn(0, max)
                        am.setStreamVolume(AudioManager.STREAM_MUSIC, target, 0)
                    } catch (_: Exception) {
                        // Sistem sesi değiştirilemezse oynatma etkilenmez.
                    }
                    result.success(null)
                }
                "getBrightness" -> {
                    val override = window.attributes.screenBrightness
                    val value = if (override >= 0f) {
                        override.toDouble()
                    } else {
                        try {
                            Settings.System.getInt(
                                contentResolver,
                                Settings.System.SCREEN_BRIGHTNESS,
                            ) / 255.0
                        } catch (_: Exception) {
                            0.5
                        }
                    }
                    result.success(value.coerceIn(0.0, 1.0))
                }
                else -> result.notImplemented()
            }
        }

        MethodChannel(messenger, "hstream/pip").setMethodCallHandler { call, result ->
            when (call.method) {
                "isSupported" -> result.success(supportsPip())
                "enterPip" -> {
                    val ratio = call.argument<Double>("aspectRatio") ?: (16.0 / 9.0)
                    result.success(enterPip(ratio))
                }
                "setAutoEnter" -> {
                    autoEnterPip = call.argument<Boolean>("enabled") ?: false
                    pipAspect = call.argument<Double>("aspectRatio") ?: (16.0 / 9.0)
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && supportsPip()) {
                        try {
                            val params = PictureInPictureParams.Builder()
                                .setAspectRatio(safeRatio(pipAspect))
                                .setAutoEnterEnabled(autoEnterPip)
                                .build()
                            setPictureInPictureParams(params)
                        } catch (_: Exception) {
                            // Cihaz PiP parametrelerini reddederse yoksay.
                        }
                    }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, "hstream/pipEvents").setStreamHandler(
            object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    pipEvents = events
                }

                override fun onCancel(arguments: Any?) {
                    pipEvents = null
                }
            }
        )

        MethodChannel(messenger, "hstream/updater").setMethodCallHandler { call, result ->
            when (call.method) {
                "canInstall" -> result.success(canInstallPackages())
                "openInstallSettings" -> {
                    openInstallSettings()
                    result.success(null)
                }
                "verifyAndInstall" -> {
                    val path = call.argument<String>("path")
                    val sha256 = call.argument<String>("sha256")
                    verifyAndInstall(path, sha256, result)
                }
                else -> result.notImplemented()
            }
        }

        ensureDownloadNotificationChannel()
        MethodChannel(messenger, "hstream/notifications").setMethodCallHandler { call, result ->
            when (call.method) {
                "requestPermission" -> requestNotificationPermission(result)
                "notifyProgress" -> {
                    val id = call.argument<Int>("id") ?: 0
                    val title = call.argument<String>("title") ?: "HStream"
                    val percent = call.argument<Int>("percent") ?: -1
                    showDownloadProgress(id, title, percent)
                    result.success(null)
                }
                "notifyComplete" -> {
                    val id = call.argument<Int>("id") ?: 0
                    val title = call.argument<String>("title") ?: "HStream"
                    showDownloadComplete(id, title)
                    result.success(null)
                }
                "cancel" -> {
                    val id = call.argument<Int>("id") ?: 0
                    cancelDownloadNotification(id)
                    result.success(null)
                }
                "startForeground" -> {
                    downloadsKeepAliveWanted = true
                    if (!activityResumed) startDownloadKeepAlive()
                    result.success(null)
                }
                "stopForeground" -> {
                    downloadsKeepAliveWanted = false
                    stopDownloadKeepAlive()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    // -------------------------------------------------------------------------
    // İndirme bildirimleri
    // -------------------------------------------------------------------------

    override fun onResume() {
        super.onResume()
        activityResumed = true
        // Uygulama ön plandayken indirmeler zaten sürer; ön plan hizmetine
        // gerek yoktur. Hizmeti kapatıp kotayı koruruz.
        if (downloadsKeepAliveWanted) stopDownloadKeepAlive()
    }

    override fun onPause() {
        // Uygulama arka plana geçerken (izin penceresi dahil) indirmelerin
        // sürmesi için ön plan hizmetini aç. Etkinlik hâlâ ön planda sayıldığı
        // bu anda başlatmak Android 12+ kısıtına takılmaz.
        if (downloadsKeepAliveWanted) startDownloadKeepAlive()
        activityResumed = false
        super.onPause()
    }

    /// İndirmeler arka planda sürsün diye ön plan hizmetini başlatır.
    private fun startDownloadKeepAlive() {
        try {
            val intent = Intent(this, DownloadKeepAliveService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                startForegroundService(intent)
            } else {
                startService(intent)
            }
        } catch (_: Exception) {
            // Hizmet başlatılamazsa indirme uygulama açıkken sürer.
        }
    }

    private fun stopDownloadKeepAlive() {
        try {
            stopService(Intent(this, DownloadKeepAliveService::class.java))
        } catch (_: Exception) {
            // Yok say.
        }
    }

    private fun notificationGranted(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED

    private fun requestNotificationPermission(result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || notificationGranted()) {
            result.success(Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU || notificationGranted())
            return
        }
        // Önceki istek yanıtlanmadan yenisi gelirse eski isteği reddet.
        pendingNotificationPermission?.success(false)
        pendingNotificationPermission = result
        requestPermissions(
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            NOTIFICATION_PERMISSION_REQUEST,
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != NOTIFICATION_PERMISSION_REQUEST) return
        val granted = grantResults.isNotEmpty() &&
            grantResults[0] == PackageManager.PERMISSION_GRANTED
        pendingNotificationPermission?.success(granted)
        pendingNotificationPermission = null
    }

    private fun ensureDownloadNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        try {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(DOWNLOAD_CHANNEL_ID) != null) return
            val channel = NotificationChannel(
                DOWNLOAD_CHANNEL_ID,
                "Downloads",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "Download progress and completion"
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        } catch (_: Exception) {
            // Kanal oluşturulamazsa bildirimler sessizce atlanır.
        }
    }

    private fun notificationId(id: Int): Int = 0x40000000 + (id and 0x3FFFFFFF)

    private fun buildNotification(id: Int, title: String, text: String): Notification.Builder {
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, DOWNLOAD_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle(title)
            .setContentText(text)
            .setSmallIcon(android.R.drawable.stat_sys_download)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
    }

    private fun showDownloadProgress(id: Int, title: String, percent: Int) {
        if (!notificationGranted()) return
        try {
            val builder = buildNotification(id, title, if (percent >= 0) "$percent%" else "…")
            if (percent >= 0) {
                builder.setProgress(100, percent.coerceIn(0, 100), false)
            } else {
                builder.setProgress(0, 0, true)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.notify(notificationId(id), builder.build())
        } catch (_: Exception) {
            // Bildirim hatası indirmeyi etkilemez.
        }
    }

    private fun showDownloadComplete(id: Int, title: String) {
        if (!notificationGranted()) return
        try {
            val launch = packageManager.getLaunchIntentForPackage(packageName)
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, DOWNLOAD_CHANNEL_ID)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }
            builder
                .setContentTitle(title)
                .setContentText("Downloaded")
                .setSmallIcon(android.R.drawable.stat_sys_download_done)
                .setOngoing(false)
                .setAutoCancel(true)
            if (launch != null) {
                val pending = android.app.PendingIntent.getActivity(
                    this,
                    notificationId(id),
                    launch,
                    android.app.PendingIntent.FLAG_UPDATE_CURRENT or
                        (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            android.app.PendingIntent.FLAG_IMMUTABLE
                        } else {
                            0
                        }),
                )
                builder.setContentIntent(pending)
            }
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.notify(notificationId(id), builder.build())
        } catch (_: Exception) {
            // Bildirim hatası indirmeyi etkilemez.
        }
    }

    private fun cancelDownloadNotification(id: Int) {
        try {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            manager.cancel(notificationId(id))
        } catch (_: Exception) {
            // Yok say.
        }
    }

    // -------------------------------------------------------------------------
    // Resim içinde resim (PiP)
    // -------------------------------------------------------------------------

    private fun supportsPip(): Boolean =
        Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)

    private fun safeRatio(value: Double): Rational {
        val clamped = value.coerceIn(0.42, 2.39)
        return Rational((clamped * 1000).toInt(), 1000)
    }

    private fun enterPip(ratio: Double): Boolean {
        if (!supportsPip()) return false
        return try {
            val params = PictureInPictureParams.Builder()
                .setAspectRatio(safeRatio(ratio))
                .build()
            enterPictureInPictureMode(params)
        } catch (_: Exception) {
            false
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        // Android 12 öncesinde otomatik PiP, ana ekrana geçişte burada açılır.
        if (autoEnterPip &&
            Build.VERSION.SDK_INT < Build.VERSION_CODES.S &&
            supportsPip() &&
            !isInPictureInPictureMode
        ) {
            enterPip(pipAspect)
        }
    }

    override fun onPictureInPictureModeChanged(
        isInPictureInPictureMode: Boolean,
        newConfig: Configuration,
    ) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        try {
            pipEvents?.success(isInPictureInPictureMode)
        } catch (_: Exception) {
            // Flutter motoru kapanmışsa olay gönderilemez; yoksay.
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        pipEvents = null
        pendingNotificationPermission = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // -------------------------------------------------------------------------
    // Güncelleme kurulumu
    // -------------------------------------------------------------------------

    private fun canInstallPackages(): Boolean =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }

    private fun openInstallSettings() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        try {
            val intent = Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:$packageName"),
            )
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
        } catch (_: Exception) {
            // Ayar ekranı açılamazsa kullanıcı elle deneyebilir.
        }
    }

    /// APK dosyasını arka planda akışlı özetleyip doğrulamayı ana iş
    /// parçacığında sürdürür. Büyük APK'lar belleğe alınmaz.
    private fun verifyAndInstall(
        path: String?,
        expectedSha256: String?,
        result: MethodChannel.Result,
    ) {
        if (path.isNullOrEmpty()) {
            result.success(mapOf("status" to "invalidFile"))
            return
        }
        val file = File(path)
        if (!file.exists() || file.length() <= 0) {
            result.success(mapOf("status" to "invalidFile"))
            return
        }
        ioExecutor.execute {
            val digest = try {
                sha256Hex(file)
            } catch (_: Exception) {
                null
            }
            mainHandler.post {
                if (digest == null) {
                    result.success(mapOf("status" to "invalidFile"))
                    return@post
                }
                // İsteğe bağlı SHA-256 doğrulaması.
                if (!expectedSha256.isNullOrEmpty() &&
                    !digest.equals(expectedSha256, ignoreCase = true)
                ) {
                    result.success(mapOf("status" to "verifyFailed"))
                    return@post
                }
                result.success(installVerifiedApk(path))
            }
        }
    }

    /// İmza ve izin kontrollerinden sonra sistem yükleyicisini açar.
    private fun installVerifiedApk(path: String): Map<String, String> {
        // İmza doğrulaması: indirilen APK mevcut uygulamayla aynı sertifikayla imzalı olmalı.
        val archiveCerts = signingDigests(path)
        val selfCerts = signingDigests(null)
        if (archiveCerts.isEmpty() || selfCerts.isEmpty() || archiveCerts != selfCerts) {
            return mapOf("status" to "verifyFailed")
        }

        if (!canInstallPackages()) {
            openInstallSettings()
            return mapOf("status" to "permissionRequired")
        }

        return try {
            val file = File(path)
            val uri = FileProvider.getUriForFile(this, "$packageName.fileprovider", file)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            mapOf("status" to "started")
        } catch (_: Exception) {
            mapOf("status" to "error")
        }
    }

    @Suppress("DEPRECATION")
    private fun signingDigests(archivePath: String?): Set<String> {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val flags = PackageManager.GET_SIGNING_CERTIFICATES
                val info = if (archivePath != null) {
                    packageManager.getPackageArchiveInfo(archivePath, flags)
                } else {
                    packageManager.getPackageInfo(packageName, flags)
                }
                val signers = info?.signingInfo?.apkContentsSigners ?: emptyArray()
                signers.map { sha256Hex(it.toByteArray()) }.toSet()
            } else {
                val flags = PackageManager.GET_SIGNATURES
                val info: PackageInfo? = if (archivePath != null) {
                    packageManager.getPackageArchiveInfo(archivePath, flags)
                } else {
                    packageManager.getPackageInfo(packageName, flags)
                }
                val signatures = info?.signatures ?: emptyArray()
                signatures.map { sha256Hex(it.toByteArray()) }.toSet()
            }
        } catch (_: Exception) {
            emptySet()
        }
    }

    private fun sha256Hex(bytes: ByteArray): String {
        val digest = MessageDigest.getInstance("SHA-256").digest(bytes)
        return digest.joinToString("") { "%02x".format(it) }
    }

    /// Dosyayı belleğe almadan parça parça özetler.
    private fun sha256Hex(file: File): String {
        val digest = MessageDigest.getInstance("SHA-256")
        file.inputStream().use { input ->
            val buffer = ByteArray(1024 * 1024)
            while (true) {
                val read = input.read(buffer)
                if (read <= 0) break
                digest.update(buffer, 0, read)
            }
        }
        return digest.digest().joinToString("") { "%02x".format(it) }
    }
}
