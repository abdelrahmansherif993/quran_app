package com.quran.reader.quran_app

import android.app.Activity
import android.content.SharedPreferences
import android.os.Bundle
import android.view.Window
import android.widget.FrameLayout

/**
 * Debug builds only: shows the home screen widget, drawn from the same
 * RemoteViews the launcher gets, so device tests can screenshot it and
 * press its buttons without adding it to a launcher.
 */
class WidgetPreviewActivity : Activity() {
    private lateinit var frame: FrameLayout
    private val prefs by lazy { MushafWidgetProvider.prefs(this) }
    private val onChange = SharedPreferences.OnSharedPreferenceChangeListener { _, _ ->
        frame.post { show() }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Android 15 draws the title bar over the content.
        requestWindowFeature(Window.FEATURE_NO_TITLE)
        val pad = (24 * resources.displayMetrics.density).toInt()
        frame = FrameLayout(this).apply { setPadding(pad, pad * 3, pad, pad * 3) }
        setContentView(frame)
        prefs.registerOnSharedPreferenceChangeListener(onChange)
        show()
    }

    override fun onDestroy() {
        prefs.unregisterOnSharedPreferenceChangeListener(onChange)
        super.onDestroy()
    }

    private fun show() {
        frame.removeAllViews()
        val density = resources.displayMetrics.density
        val width = (resources.displayMetrics.widthPixels / density).toInt() - 48
        frame.addView(
            MushafWidgetProvider.views(this, width, 360).apply(this, frame),
            FrameLayout.LayoutParams(FrameLayout.LayoutParams.MATCH_PARENT, (360 * density).toInt()),
        )
    }
}
