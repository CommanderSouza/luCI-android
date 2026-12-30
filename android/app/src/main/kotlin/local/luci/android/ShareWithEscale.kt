package local.luci.android

import android.content.Context
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit
import local.escale.integration.EscaleProvider
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject

/**
 * What Escale can ask the router app: how the saved routers are. Never a password, an address, a network's name or a device,
 * and nothing that changes a router.
 *
 * `status` answers at once with what was last seen. `refresh` asks the routers and answers when that is done; it is its own
 * call because the routers may be slow or far away, and because Android lets this app use the network while Escale waits for it.
 */
class ShareWithEscale : EscaleProvider() {
    override fun answer(context: Context, method: String, arg: String?, extras: Bundle?): Bundle? = when (method) {
        "status" -> status(context)
        "refresh" -> {
            Routers.refresh(context)
            status(context)
        }
        else -> null
    }

    private fun status(context: Context): Bundle {
        val routers = Routers.kept(context)
        fun <T> each(read: (JSONObject) -> T) = routers.map(read)
        return Bundle().apply {
            putBoolean("ready", routers.isNotEmpty())
            putStringArray("ids", each { it.getString("id") }.toTypedArray())
            putStringArray("names", each { it.getString("name") }.toTypedArray())
            putBooleanArray("reachable", each { it.getBoolean("reachable") }.toBooleanArray())
            // 1 is up, 0 down, and -1 where the router did not say; the numbers after it are -1 then too
            putIntArray("internet", each { if (!it.has("internet")) -1 else if (it.getBoolean("internet")) 1 else 0 }.toIntArray())
            putIntArray("clients", each { it.optInt("clients", -1) }.toIntArray())
            putLongArray("uptimes", each { it.optLong("uptime", -1) }.toLongArray())
            putLongArray("times", each { it.optLong("time") }.toLongArray())
        }
    }
}

/** The routers' state as Escale may see it, read by the app's Dart code in an engine without a screen. */
internal object Routers {
    /** Escale may ask often; the routers are asked at most this often. */
    private const val AGE = 45_000L
    private const val TIMEOUT = 20_000L

    private var asked = 0L

    fun kept(context: Context): List<JSONObject> = try {
        val list = JSONArray(prefs(context).getString("routers", null) ?: "[]")
        List(list.length()) { list.getJSONObject(it) }
    } catch (_: JSONException) {
        emptyList()
    }

    /** The next [refresh] asks the routers again: something may have been changed in the app. */
    fun outdated() {
        asked = 0
    }

    /** Asks the routers, unless that was just done. Waits for them, so never on the main thread. */
    @Synchronized
    fun refresh(context: Context) {
        val now = SystemClock.elapsedRealtime()
        if (asked != 0L && now - asked < AGE) return
        val read = read(context.applicationContext) ?: return
        asked = now
        // A router that is out of reach keeps what was last seen of it, with the time of that.
        val before = kept(context).associateBy { it.getString("id") }
        val routers = JSONArray(read.map { router -> before[router.getString("id")]?.takeIf { !router.getBoolean("reachable") }?.put("reachable", false) ?: router })
        val text = routers.toString()
        if (text == prefs(context).getString("routers", null)) return
        prefs(context).edit().putString("routers", text).apply()
        EscaleProvider.changed(context)
    }

    private fun read(context: Context): List<JSONObject>? {
        val done = CountDownLatch(1)
        var answer: List<JSONObject>? = null
        var engine: FlutterEngine? = null
        val main = Handler(Looper.getMainLooper())
        main.post {
            val loader = FlutterInjector.instance().flutterLoader()
            loader.startInitialization(context)
            loader.ensureInitializationComplete(context, null)
            engine = FlutterEngine(context).apply {
                MethodChannel(dartExecutor.binaryMessenger, "local.luci/share").setMethodCallHandler { call, result ->
                    if (call.method == "routers") {
                        answer = (call.arguments as? List<*>)?.map { JSONObject(it as Map<*, *>) }
                        result.success(null)
                        done.countDown()
                    } else result.notImplemented()
                }
                dartExecutor.executeDartEntrypoint(
                    DartExecutor.DartEntrypoint(loader.findAppBundlePath(), "package:luci_mobile/services/share_with_escale.dart", "shareWithEscale"),
                )
            }
        }
        done.await(TIMEOUT, TimeUnit.MILLISECONDS)
        main.post { engine?.destroy() }
        return answer
    }

    private fun prefs(context: Context) = context.getSharedPreferences("escale_share", Context.MODE_PRIVATE)
}
