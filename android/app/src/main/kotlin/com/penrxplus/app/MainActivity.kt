package com.penrxplus.app

import android.content.ClipData
import android.content.Intent
import android.content.pm.PackageManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val SHARE_CHANNEL = "com.penrxplus.app/share"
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
    }
}
