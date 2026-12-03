package com.qwixicyber.jarvismobile

import android.Manifest
import android.app.Activity
import android.app.AlertDialog
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.net.http.SslError
import android.os.Bundle
import android.security.SslCertificate
import android.view.View
import android.view.ViewGroup
import android.webkit.*
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.TextView
import android.widget.Toast
import java.security.MessageDigest

class MainActivity : Activity() {
    private lateinit var web: WebView
    private lateinit var address: EditText
    private var pendingPermission: PermissionRequest? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        title = "JARVIS"
        buildScreen()
        configureWebView()
        val saved = getPreferences(MODE_PRIVATE).getString("dashboard_url", "") ?: ""
        if (saved.isNotBlank()) address.setText(saved)
    }

    private fun buildScreen() {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(18, 22, 18, 12)
        }
        val heading = TextView(this).apply {
            text = "JARVIS"
            textSize = 26f
            setPadding(0, 0, 0, 14)
        }
        address = EditText(this).apply {
            hint = "Dashboard URL (e.g. https://192.168.1.10:8001)"
            singleLine = true
            textSize = 14f
            setText("https://")
        }
        val connect = Button(this).apply {
            text = "CONNECT"
            setOnClickListener { connectToDashboard() }
        }
        web = WebView(this).apply { visibility = View.GONE }
        root.addView(heading)
        root.addView(address, LinearLayout.LayoutParams(-1, -2))
        root.addView(connect, LinearLayout.LayoutParams(-1, -2))
        root.addView(web, LinearLayout.LayoutParams(-1, 0, 1f))
        setContentView(root)
    }

    @Suppress("SetJavaScriptEnabled")
    private fun configureWebView() {
        web.settings.javaScriptEnabled = true
        web.settings.domStorageEnabled = true
        web.settings.mediaPlaybackRequiresUserGesture = false
        web.settings.allowFileAccess = false
        web.settings.allowContentAccess = false
        web.webViewClient = object : WebViewClient() {
            override fun onPageStarted(view: WebView?, url: String?, favicon: Bitmap?) {
                super.onPageStarted(view, url, favicon)
            }

            override fun onReceivedSslError(view: WebView?, handler: SslErrorHandler, error: SslError) {
                val host = error.url.substringAfter("://").substringBefore("/")
                val fingerprint = certificateFingerprint(error.certificate)
                val prefs = getPreferences(MODE_PRIVATE)
                val trusted = prefs.getString("trusted_$host", null)
                if (trusted == fingerprint && fingerprint.isNotBlank()) {
                    handler.proceed()
                    return
                }
                AlertDialog.Builder(this@MainActivity)
                    .setTitle("Unverified JARVIS certificate")
                    .setMessage(
                        "This local server uses a self-signed TLS certificate. " +
                        "Only continue if this is your own JARVIS computer and you are on its trusted network.\n\n" +
                        "Host: $host\nSHA-256: $fingerprint\n\n" +
                        "Trust this certificate on this phone?"
                    )
                    .setNegativeButton("Cancel") { _, _ -> handler.cancel() }
                    .setPositiveButton("Trust & continue") { _, _ ->
                        prefs.edit().putString("trusted_$host", fingerprint).apply()
                        handler.proceed()
                    }
                    .setOnCancelListener { handler.cancel() }
                    .show()
            }

            override fun shouldOverrideUrlLoading(view: WebView, request: WebResourceRequest): Boolean {
                val scheme = request.url.scheme ?: return true
                return scheme != "https"
            }
        }
        web.webChromeClient = object : WebChromeClient() {
            override fun onPermissionRequest(request: PermissionRequest) {
                val wantsAudio = request.resources.contains(PermissionRequest.RESOURCE_AUDIO_CAPTURE)
                val wantsVideo = request.resources.contains(PermissionRequest.RESOURCE_VIDEO_CAPTURE)
                val needed = mutableListOf<String>()
                if (wantsAudio && checkSelfPermission(Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED)
                    needed.add(Manifest.permission.RECORD_AUDIO)
                if (wantsVideo && checkSelfPermission(Manifest.permission.CAMERA) != PackageManager.PERMISSION_GRANTED)
                    needed.add(Manifest.permission.CAMERA)
                if (needed.isEmpty()) {
                    request.grant(request.resources)
                } else {
                    pendingPermission = request
                    requestPermissions(needed.toTypedArray(), 41)
                }
            }

            override fun onPermissionRequestCanceled(request: PermissionRequest) {
                if (pendingPermission == request) pendingPermission = null
            }
        }
    }

    private fun certificateFingerprint(cert: SslCertificate): String {
        return try {
            val state = SslCertificate.saveState(cert)
            val bytes = state?.getByteArray("x509-certificate")
            if (bytes == null) "unavailable"
            else MessageDigest.getInstance("SHA-256").digest(bytes)
                .joinToString(":") { "%02X".format(it) }
        } catch (_: Exception) { "unavailable" }
    }

    private fun connectToDashboard() {
        var raw = address.text.toString().trim().trimEnd('/')
        if (raw.isEmpty()) {
            address.error = "Enter the JARVIS dashboard URL"
            return
        }
        if (!raw.startsWith("https://", true)) {
            Toast.makeText(this, "Use the secure HTTPS URL shown by JARVIS", Toast.LENGTH_LONG).show()
            return
        }
        val parsed = android.net.Uri.parse(raw)
        if (parsed.host.isNullOrBlank() || parsed.port !in 1..65535) {
            address.error = "Enter the full URL including port"
            return
        }
        getPreferences(MODE_PRIVATE).edit().putString("dashboard_url", raw).apply()
        address.visibility = View.GONE
        web.visibility = View.VISIBLE
        web.loadUrl(raw)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 41) {
            val request = pendingPermission
            pendingPermission = null
            if (request != null && grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED })
                request.grant(request.resources)
            else request?.deny()
        }
    }

    override fun onBackPressed() {
        if (::web.isInitialized && web.visibility == View.VISIBLE && web.canGoBack()) {
            web.goBack()
        } else if (::web.isInitialized && web.visibility == View.VISIBLE) {
            web.visibility = View.GONE
            address.visibility = View.VISIBLE
        } else {
            super.onBackPressed()
        }
    }

    override fun onDestroy() {
        if (::web.isInitialized) web.destroy()
        super.onDestroy()
    }
}
