package local.luci.android

import android.app.SearchManager
import android.content.Intent
import android.content.res.Configuration
import android.graphics.drawable.ColorDrawable
import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread
import local.escale.theme.EscaleTheme

class MainActivity : FlutterActivity() {
    private var theme: MethodChannel? = null
    private var asked: MethodChannel? = null

    /** What the app was opened for and has not shown yet: `router` or `search`, see lib/services/launch_request.dart. */
    private var request: Map<String, String>? = null
    private val tellTheme = { runOnUiThread { theme?.invokeMethod("changed", EscaleTheme.look(this)) } }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState == null) request = requestOf(intent)
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val dark = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
        EscaleTheme.background(this, dark)?.let { window.setBackgroundDrawable(ColorDrawable(it)) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        theme = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "local.escale/theme").also {
            it.setMethodCallHandler { call, result ->
                if (call.method == "look") result.success(EscaleTheme.look(this)) else result.notImplemented()
            }
        }
        EscaleTheme.onChanged = tellTheme
        asked = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "local.luci/launch").also {
            it.setMethodCallHandler { call, result ->
                if (call.method == "take") result.success(request.also { request = null }) else result.notImplemented()
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (EscaleTheme.onChanged === tellTheme) EscaleTheme.onChanged = null
        theme?.setMethodCallHandler(null)
        theme = null
        asked?.setMethodCallHandler(null)
        asked = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        request = requestOf(intent) ?: return
        asked?.invokeMethod("asked", null)
    }

    /** Escale opens a router by the id it was given, and searches the clients. Neither changes anything on a router. */
    private fun requestOf(intent: Intent): Map<String, String>? = when (intent.action) {
        "local.luci.action.OPEN" -> intent.getStringExtra("id")?.let { mapOf("router" to it) }
        Intent.ACTION_SEARCH -> intent.getStringExtra(SearchManager.QUERY)?.let { mapOf("search" to it) }
        else -> null
    }

    // The routers may have been changed here, or signed out of.
    override fun onStop() {
        super.onStop()
        Routers.outdated()
    }

    // Broadcasts can be missed (a stopped app gets none), so ask again whenever the app comes back.
    override fun onResume() {
        super.onResume()
        thread { EscaleTheme.refresh(applicationContext) }
    }
}
