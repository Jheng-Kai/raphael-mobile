package org.raphael.raphael_mobile

import android.net.ConnectivityManager
import android.net.LinkProperties
import android.net.Network
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private val changes = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) = changed()
        override fun onLost(network: Network) = changed()
        override fun onLinkPropertiesChanged(network: Network, properties: LinkProperties) = changed()

        private fun changed() = runOnUiThread { channel?.invokeMethod("network", null) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "raphael/phone").apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "protectPicture" -> {
                        val flag = WindowManager.LayoutParams.FLAG_SECURE
                        if (call.arguments == true) window.addFlags(flag) else window.clearFlags(flag)
                        result.success(null)
                    }
                    "zones" -> result.success(java.util.TimeZone.getAvailableIDs().toList())
                    "timeZone" -> result.success(java.util.TimeZone.getDefault().id)
                    "directory" -> result.success(noBackupFilesDir.absolutePath)
                    else -> result.notImplemented()
                }
            }
        }
        getSystemService(ConnectivityManager::class.java).registerDefaultNetworkCallback(changes)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        getSystemService(ConnectivityManager::class.java).unregisterNetworkCallback(changes)
        channel?.setMethodCallHandler(null)
        channel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
