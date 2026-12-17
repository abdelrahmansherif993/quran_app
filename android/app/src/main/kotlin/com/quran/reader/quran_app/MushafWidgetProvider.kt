package com.quran.reader.quran_app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

/**
 * Home screen widget: reads the Quran from the last page, one screen (part)
 * at a time, with "next" and "previous" buttons. Pressing the text opens the
 * app at the same page.
 *
 * Shares its place with the app through [prefs]; the app reaches them from
 * MainActivity (see lib/core/services/home_screen_widget.dart).
 */
class MushafWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, views(context))
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            ACTION_NEXT -> move(context, +1)
            ACTION_PREV -> move(context, -1)
            else -> super.onReceive(context, intent)
        }
    }

    private fun move(context: Context, step: Int) {
        val prefs = prefs(context)
        var page = currentPage(context)
        var part = prefs.getInt(KEY_PART, 0)
        val parts = MushafPages.page(context, page).parts.size
        part += step
        if (part >= parts) {
            if (page < MushafPages.TOTAL) { page++; part = 0 } else part = parts - 1
        } else if (part < 0) {
            if (page > 1) { page--; part = MushafPages.page(context, page).parts.size - 1 } else part = 0
        }
        prefs.edit()
            .putInt(KEY_PAGE, page)
            .putInt(KEY_PART, part)
            .putLong(KEY_MOVED_AT, System.currentTimeMillis())
            .apply()
        refreshAll(context)
    }

    companion object {
        private const val ACTION_NEXT = "com.quran.reader.quran_app.widget.NEXT"
        private const val ACTION_PREV = "com.quran.reader.quran_app.widget.PREV"
        private const val KEY_PAGE = "page"
        private const val KEY_PART = "part"
        private const val KEY_MOVED_AT = "movedAt"

        internal fun prefs(context: Context) =
            context.getSharedPreferences("MushafWidget", Context.MODE_PRIVATE)

        private fun currentPage(context: Context): Int =
            prefs(context).getInt(KEY_PAGE, 1).coerceIn(1, MushafPages.TOTAL)

        /** The app's page: shown from its start, unless already on it. */
        fun showPage(context: Context, page: Int) {
            val prefs = prefs(context)
            if (prefs.contains(KEY_PAGE) && prefs.getInt(KEY_PAGE, 1) == page) return
            prefs.edit().putInt(KEY_PAGE, page).putInt(KEY_PART, 0).apply()
            refreshAll(context)
        }

        /** Where the reader got to by turning pages on the widget, if they did. */
        fun movedOnWidget(context: Context): Map<String, Long>? {
            val prefs = prefs(context)
            if (!prefs.contains(KEY_MOVED_AT)) return null
            return mapOf(
                "page" to currentPage(context).toLong(),
                "movedAt" to prefs.getLong(KEY_MOVED_AT, 0),
            )
        }

        fun refreshAll(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, MushafWidgetProvider::class.java))
            for (id in ids) manager.updateAppWidget(id, views(context))
        }

        internal fun views(context: Context): RemoteViews {
            val page = currentPage(context)
            val data = MushafPages.page(context, page)
            val partIndex = prefs(context).getInt(KEY_PART, 0).coerceIn(0, data.parts.size - 1)
            val part = data.parts[partIndex]

            val views = RemoteViews(context.packageName, R.layout.mushaf_widget)
            views.setTextViewText(R.id.widget_title, data.title)
            val pageLabel = "صفحة ${arabic(page)} • الجزء ${arabic(data.juz)}" +
                if (data.parts.size > 1) "  (${arabic(partIndex + 1)}/${arabic(data.parts.size)})" else ""
            views.setTextViewText(R.id.widget_page, pageLabel)

            if (part.header != null) {
                views.setViewVisibility(R.id.widget_surah, View.VISIBLE)
                views.setTextViewText(R.id.widget_surah, part.header)
            } else {
                views.setViewVisibility(R.id.widget_surah, View.GONE)
            }
            views.setViewVisibility(R.id.widget_basmala, if (part.basmala) View.VISIBLE else View.GONE)
            views.setTextViewText(R.id.widget_text, part.text)

            val atStart = page == 1 && partIndex == 0
            val atEnd = page == MushafPages.TOTAL && partIndex == data.parts.size - 1
            views.setViewVisibility(R.id.widget_prev, if (atStart) View.INVISIBLE else View.VISIBLE)
            views.setViewVisibility(R.id.widget_next, if (atEnd) View.INVISIBLE else View.VISIBLE)

            views.setOnClickPendingIntent(R.id.widget_next, broadcast(context, ACTION_NEXT, 1))
            views.setOnClickPendingIntent(R.id.widget_prev, broadcast(context, ACTION_PREV, 2))
            val open = PendingIntent.getActivity(
                context, 0,
                Intent(context, MainActivity::class.java)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            views.setOnClickPendingIntent(R.id.widget_body, open)
            views.setOnClickPendingIntent(R.id.widget_header, open)
            return views
        }

        private fun broadcast(context: Context, action: String, code: Int): PendingIntent =
            PendingIntent.getBroadcast(
                context, code,
                Intent(context, MushafWidgetProvider::class.java).setAction(action),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )

        private fun arabic(n: Int): String =
            n.toString().map { if (it in '0'..'9') '٠' + (it - '0') else it }.joinToString("")
    }
}

/** The widget's Quran text, from the app's assets/widget/pages.jsonl. */
object MushafPages {
    const val TOTAL = 604

    class Part(val header: String?, val basmala: Boolean, val text: String)
    class Page(val title: String, val juz: Int, val parts: List<Part>)

    private var cached: Pair<Int, Page>? = null

    @Synchronized
    fun page(context: Context, number: Int): Page {
        cached?.let { if (it.first == number) return it.second }
        val line = context.assets.open("flutter_assets/assets/widget/pages.jsonl")
            .bufferedReader(Charsets.UTF_8)
            .useLines { lines -> lines.drop(number - 1).first() }
        val json = JSONObject(line)
        val partsJson = json.getJSONArray("p")
        val parts = (0 until partsJson.length()).map { i ->
            val p = partsJson.getJSONObject(i)
            Part(
                header = if (p.has("h")) p.getString("h") else null,
                basmala = p.optInt("b", 0) == 1,
                text = p.getString("x"),
            )
        }
        val page = Page(json.getString("t"), json.getInt("j"), parts)
        cached = number to page
        return page
    }
}
