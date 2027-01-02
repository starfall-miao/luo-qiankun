package com.qiankunyi.qiankunyi_app

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * 落·乾坤 主 Activity。
 *
 * 除默认的 FlutterActivity 外，仅额外提供应用内更新用的 MethodChannel
 * `luo_qiankun/updater`：
 *   installApk(path) → 通过 FileProvider 把缓存目录里的 APK 交给系统安装器。
 * 返回值：
 *   "started"             已拉起系统安装界面
 *   "permission_required" 需要用户先允许「安装未知应用」，已跳转系统设置页
 * 失败时走 result.error(code, message, null)。
 */
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "installApk" -> {
                        val path = call.argument<String>("path")
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_ARGUMENT", "缺少安装包路径", null)
                        } else {
                            installApk(path, result)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun installApk(path: String, result: MethodChannel.Result) {
        try {
            val apkFile = File(path)
            if (!apkFile.exists()) {
                result.error("FILE_NOT_FOUND", "安装包不存在：$path", null)
                return
            }
            // Android 8.0+ 安装 APK 需要「安装未知应用」授权；未授权时先跳到对应系统设置页
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                !packageManager.canRequestPackageInstalls()
            ) {
                val settingsIntent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName")
                )
                startActivity(settingsIntent)
                result.success("permission_required")
                return
            }
            // FileProvider authority = "${applicationId}.fileprovider"（见 AndroidManifest.xml）
            val apkUri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                apkFile
            )
            val installIntent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(apkUri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(installIntent)
            result.success("started")
        } catch (e: Exception) {
            result.error("INSTALL_FAILED", e.message ?: "无法启动系统安装器", null)
        }
    }

    companion object {
        private const val UPDATER_CHANNEL = "luo_qiankun/updater"
    }
}
