package com.example.mini_mart_flutter

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val invoices = InvoicePdf(this)

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "mini_mart/invoice_pdf")
            .setMethodCallHandler(invoices)
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (!invoices.handle(requestCode, resultCode, data?.data)) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }
}
