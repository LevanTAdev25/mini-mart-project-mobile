package com.example.mini_mart_flutter

import android.app.Activity
import android.content.Intent
import android.graphics.pdf.PdfDocument
import android.net.Uri
import android.text.StaticLayout
import android.text.TextPaint
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class InvoicePdf(private val activity: Activity) : MethodChannel.MethodCallHandler {
    private val requestCode = 4812
    private data class Document(val text: String?, val bytes: ByteArray?, val result: MethodChannel.Result)
    private var pending: Document? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val excel = call.method == "saveExcel"
        if (!excel && call.method != "save") return result.notImplemented()
        val text = call.argument<String>("text")
        val bytes = if (excel) call.argument<ByteArray>("bytes") else null
        val invalid = if (excel) bytes == null || bytes.isEmpty() else text.isNullOrBlank()
        if (pending != null || invalid) return result.error("invalid", null, null)
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = if (excel) "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
                else "application/pdf"
            putExtra(Intent.EXTRA_TITLE, call.argument<String>("name"))
        }
        pending = Document(text, bytes, result)
        try {
            activity.startActivityForResult(intent, requestCode)
        } catch (_: Exception) {
            pending = null
            result.error("picker", null, null)
        }
    }

    fun handle(request: Int, status: Int, uri: Uri?): Boolean {
        if (request != requestCode) return false
        val (text, bytes, result) = pending ?: return false
        pending = null
        if (status != Activity.RESULT_OK || uri == null) {
            result.success(false)
            return true
        }
        Thread {
            try {
                if (bytes != null) {
                    checkNotNull(activity.contentResolver.openOutputStream(uri)).use { it.write(bytes) }
                } else {
                    write(uri, checkNotNull(text))
                }
                activity.runOnUiThread { result.success(true) }
            } catch (_: Exception) {
                activity.runOnUiThread { result.error("write", null, null) }
            }
        }.start()
        return true
    }

    private fun write(uri: Uri, text: String) {
        val paint = TextPaint(TextPaint.ANTI_ALIAS_FLAG).apply { textSize = 14f }
        val layout = StaticLayout.Builder.obtain(text, 0, text.length, paint, 515)
            .setLineSpacing(5f, 1f).build()
        val pdf = PdfDocument()
        try {
            var start = 0
            var number = 1
            while (start < layout.lineCount) {
                val top = layout.getLineTop(start)
                var end = start + 1
                while (end < layout.lineCount && layout.getLineBottom(end) - top <= 762) end++
                val page = pdf.startPage(PdfDocument.PageInfo.Builder(595, 842, number++).create())
                try {
                    page.canvas.translate(40f, 40f - top)
                    page.canvas.clipRect(0, top, 515, layout.getLineTop(end))
                    layout.draw(page.canvas)
                } finally {
                    pdf.finishPage(page)
                }
                start = end
            }
            checkNotNull(activity.contentResolver.openOutputStream(uri)).use { pdf.writeTo(it) }
        } finally {
            pdf.close()
        }
    }
}
