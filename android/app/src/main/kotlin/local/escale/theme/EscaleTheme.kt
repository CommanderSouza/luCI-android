package local.escale.theme

// Escale's theme for an app drawn by Flutter. The Compose apps share one client file (Escale's
// core/theme-contract/client/EscaleTheme.kt); this one asks the same provider, by the same contract
// (docs/theme-contract.md there), and hands the answer to lib/design/escale_theme.dart.

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.util.Log
import org.json.JSONException
import org.json.JSONObject
import kotlin.concurrent.thread

/**
 * The launcher's palette and roundness, or the device's own colours when Escale is not installed.
 * The last known theme is kept, so the app never waits for the launcher.
 */
object EscaleTheme {
    private val lock = Any()

    /** Told on the asking thread when the kept theme has changed. The app's window sets it. */
    @Volatile var onChanged: (() -> Unit)? = null

    /** The kept theme, without asking anyone. Escale's, or null without it. */
    private fun kept(context: Context): JSONObject? = try {
        prefs(context).getString("theme", null)?.let(::JSONObject)
    } catch (_: JSONException) {
        null
    }

    /**
     * What to draw with: `light` and `dark`, from a role's name in Material's ColorScheme to its ARGB
     * colour, and Escale's `corner` in dp. Without Escale the colours are the device's, as far as this
     * Android tells them, and there is no corner.
     */
    fun look(context: Context): Map<String, Any?> {
        val theme = kept(context)
        return mapOf(
            "corner" to theme?.optInt("corner", 12),
            "light" to (theme?.colors("light") ?: deviceColors(context, false)),
            "dark" to (theme?.colors("dark") ?: deviceColors(context, true)),
        )
    }

    /** The colour behind the app before it has drawn anything. */
    fun background(context: Context, dark: Boolean): Int? {
        val roles = look(context)[if (dark) "dark" else "light"] as Map<*, *>
        return (roles["surfaceContainer"] as? Number)?.toInt()
    }

    /** Asks Escale for its theme and keeps it. Not for the main thread: the launcher may have to start. */
    fun refresh(context: Context): Unit = synchronized(lock) {
        val escale = launcher(context)
        if (escale == null) {
            keep(context, null)
            return
        }
        try {
            val answer = context.contentResolver.call("$escale.theme", "theme", null, null) ?: return
            if (answer.getInt("version") != 1) return
            keep(
                context,
                JSONObject()
                    .put("corner", answer.getInt("corner", 12).coerceIn(0, 64))
                    .put("light", colors(answer, "light"))
                    .put("dark", colors(answer, "dark")),
            )
        } catch (e: Exception) {
            Log.w("EscaleTheme", "Escale did not answer, keeping the last theme", e)
        }
    }

    /**
     * The launcher to follow. A test build prefers a test Escale, and follows the real one where that is
     * the only one: the theme is open to every app, unlike what the two share in ShareWithEscale.
     */
    private fun launcher(context: Context): String? {
        val candidates = if (context.packageName.endsWith(".debug")) listOf("$ESCALE.debug", ESCALE) else listOf(ESCALE)
        return candidates.firstOrNull { context.packageManager.resolveContentProvider("$it.theme", 0)?.packageName == it }
    }

    private fun keep(context: Context, new: JSONObject?) {
        val text = new?.toString()
        val prefs = prefs(context)
        if (text == prefs.getString("theme", null)) return
        prefs.edit().putString("theme", text).apply()
        onChanged?.invoke()
    }

    private fun prefs(context: Context) = context.getSharedPreferences("escale_theme", Context.MODE_PRIVATE)

    private fun colors(answer: Bundle, key: String): JSONObject {
        val bundle = answer.getBundle(key) ?: Bundle.EMPTY
        // Sorted, so that the same theme is always the same text
        return JSONObject().also { for (role in bundle.keySet().sorted()) it.put(role, bundle.getInt(role)) }
    }

    private fun JSONObject.colors(key: String): Map<String, Int> {
        val roles = optJSONObject(key) ?: return emptyMap()
        return roles.keys().asSequence().associateWith { roles.getInt(it) }
    }

    /** Android names its roles from 14 on. Before, there is only the accent (12 and 13), or nothing. */
    private fun deviceColors(context: Context, dark: Boolean): Map<String, Int> {
        if (Build.VERSION.SDK_INT < 31) return emptyMap()
        if (Build.VERSION.SDK_INT < 34) return mapOf("seed" to context.getColor(android.R.color.system_accent1_500))
        val mode = if (dark) "dark" else "light"
        return ROLES.mapNotNull { role ->
            val name = role.replace(Regex("[A-Z]")) { "_" + it.value.lowercase() }
            val id = context.resources.getIdentifier("system_${name}_$mode", "color", "android")
            if (id == 0) null else role to context.getColor(id)
        }.toMap()
    }

    private const val ESCALE = "local.escale.android"

    private val ROLES = listOf(
        "primary", "onPrimary", "primaryContainer", "onPrimaryContainer",
        "secondary", "onSecondary", "secondaryContainer", "onSecondaryContainer",
        "tertiary", "onTertiary", "tertiaryContainer", "onTertiaryContainer",
        "error", "onError", "errorContainer", "onErrorContainer",
        "surface", "onSurface", "onSurfaceVariant", "surfaceDim", "surfaceBright",
        "surfaceContainerLowest", "surfaceContainerLow", "surfaceContainer", "surfaceContainerHigh", "surfaceContainerHighest",
        "outline", "outlineVariant",
    )
}

/** Escale's `local.escale.THEME_CHANGED`. The intent only prompts a fresh read, so its sender does not matter. */
class EscaleThemeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pending = goAsync()
        thread {
            try {
                EscaleTheme.refresh(context.applicationContext)
            } finally {
                pending.finish()
            }
        }
    }
}
