package app.opendisplay.android.ui

import android.content.Context

/** The receiver's own settings; same keys and meaning as the iOS app's @AppStorage. */
class AppPrefs(context: Context) {
    private val prefs = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    val lowLatencyDefault = context.packageName.endsWith(".debug")
    val lowLatencyDecode: Boolean
        get() = prefs.getBoolean(KEY_LOW_LATENCY, lowLatencyDefault)

    var showAnalytics: Boolean
        get() = prefs.getBoolean(KEY_SHOW_ANALYTICS, false)
        set(v) = prefs.edit().putBoolean(KEY_SHOW_ANALYTICS, v).apply()

    var hasConnectedBefore: Boolean
        get() = prefs.getBoolean("hasConnectedBefore", false)
        set(v) = prefs.edit().putBoolean("hasConnectedBefore", v).apply()

    var onboardingDismissed: Boolean
        get() = prefs.getBoolean("onboardingDismissed", false)
        set(v) = prefs.edit().putBoolean("onboardingDismissed", v).apply()

    companion object {
        const val FILE = "settings"
        const val KEY_LOW_LATENCY = "lowLatencyDecode"
        const val KEY_SHOW_ANALYTICS = "showAnalytics"
    }
}
