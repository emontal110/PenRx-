package com.penrxplus.app

import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val SHARE_CHANNEL = "com.penrxplus.app/share"
        private const val UPDATER_CHANNEL = "com.penrxplus.app/updater"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SHARE_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "shareFileToWhatsApp") {
                    val filePath = call.argument<String>("path") ?: ""
                    val phoneJid = call.argument<String>("phoneJid") ?: ""
                    val caption = call.argument<String>("caption") ?: ""
                    val mimeType = call.argument<String>("mimeType") ?: "application/pdf"

                    val file = File(filePath)
                    if (!file.exists() || file.length() == 0L) {
                        result.error("FILE_MISSING", "تعذر العثور على ملف الروشتة", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val uri = FileProvider.getUriForFile(
                            this,
                            "$packageName.fileprovider",
                            file
                        )
                        val clipData = ClipData.newUri(contentResolver, "prescription_file", uri)
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = mimeType
                            putExtra(Intent.EXTRA_STREAM, uri)
                            this.clipData = clipData
                            if (caption.isNotBlank()) {
                                putExtra(Intent.EXTRA_TEXT, caption)
                            }
                            if (phoneJid.isNotBlank()) {
                                putExtra("jid", "$phoneJid@s.whatsapp.net")
                            }
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }

                        fun isInstalled(pkg: String): Boolean {
                            return try {
                                packageManager.getPackageInfo(pkg, 0)
                                true
                            } catch (_: PackageManager.NameNotFoundException) {
                                false
                            }
                        }

                        val targetPkg = when {
                            isInstalled("com.whatsapp") -> "com.whatsapp"
                            isInstalled("com.whatsapp.w4b") -> "com.whatsapp.w4b"
                            else -> null
                        }

                        if (targetPkg != null) {
                            intent.setPackage(targetPkg)
                            startActivity(intent)
                        } else {
                            val chooser = Intent.createChooser(intent, "مشاركة الروشتة")
                            chooser.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            startActivity(chooser)
                        }
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SHARE_FAILED", e.message ?: "تعذر فتح واتساب", null)
                    }
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, UPDATER_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "installApk") {
                    val apkPath = call.argument<String>("path") ?: ""
                    val apkFile = File(apkPath)
                    if (!apkFile.exists() || apkFile.length() == 0L) {
                        result.error("APK_MISSING", "ملف التحديث غير موجود", null)
                        return@setMethodCallHandler
                    }
                    try {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            !packageManager.canRequestPackageInstalls()
                        ) {
                            val permIntent = Intent(
                                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                                Uri.parse("package:$packageName")
                            ).apply {
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(permIntent)
                            result.success("PERMISSION_REQUIRED")
                            return@setMethodCallHandler
                        }

                        val apkUri = FileProvider.getUriForFile(
                            this,
                            "$packageName.fileprovider",
                            apkFile
                        )
                        val installIntent = Intent(Intent.ACTION_VIEW).apply {
                            setDataAndType(apkUri, "application/vnd.android.package-archive")
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(installIntent)
                        result.success("STARTED")
                    } catch (e: Exception) {
                        result.error("INSTALL_FAILED", e.message ?: "تعذر تشغيل مثبّت التحديث", null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
