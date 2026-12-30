package local.luci.android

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
    private val tellTheme = { runOnUiThread { theme?.invokeMethod("changed", EscaleTheme.look(this)) } }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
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
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        if (EscaleTheme.onChanged === tellTheme) EscaleTheme.onChanged = null
        theme?.setMethodCallHandler(null)
        theme = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    // Broadcasts can be missed (a stopped app gets none), so ask again whenever the app comes back.
    override fun onResume() {
        super.onResume()
        thread { EscaleTheme.refresh(applicationContext) }
    }
}
