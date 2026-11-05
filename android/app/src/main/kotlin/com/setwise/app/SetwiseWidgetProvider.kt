package com.setwise.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.SystemClock
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * The Setwise home-screen widget (D24). It draws the snapshot the app last pushed through
 * home_widget (lib/features/home_widget): the workout in progress, the last finished one, or none
 * yet. It shows a bold title, one line and the button; the state ("In progress", "Last workout")
 * is in the spoken description. Every string comes translated from the app; the strings.xml texts
 * are only for the first draw before the app has run. The elapsed time is a Chronometer, so it
 * ticks with no app process.
 *
 * The button opens Setwise on setwise://widget/workout (start or resume a workout); anywhere else
 * opens it on Train (setwise://widget/open). Dart handles both; Flutter's deep linking is off.
 */
class SetwiseWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val snapshot = Snapshot.read(context, widgetData)
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, views(context, snapshot, appWidgetManager.getAppWidgetOptions(id)))
        }
    }

    /** Before Android 12 the layout is picked here from the size; from 12 the system picks it. */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) return
        val snapshot = Snapshot.read(context, HomeWidgetPlugin.getData(context))
        appWidgetManager.updateAppWidget(appWidgetId, views(context, snapshot, newOptions))
    }

    private fun views(context: Context, snapshot: Snapshot, options: Bundle?): RemoteViews {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            return RemoteViews(
                Layout.entries.associate { SizeF(it.minWidthDp, it.minHeightDp) to it.build(context, snapshot) },
            )
        }
        // In portrait the widget is its minimum width by its maximum height.
        val width = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH) ?: 0
        val height = options?.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT) ?: 0
        return Layout.forSize(width.toFloat(), height.toFloat()).build(context, snapshot)
    }

    /** The three layouts and the smallest size (dp) each is drawn at. */
    private enum class Layout(val res: Int, val minWidthDp: Float, val minHeightDp: Float) {
        NARROW(R.layout.setwise_widget_narrow, 100f, 40f),
        COMPACT(R.layout.setwise_widget_compact, 200f, 40f),
        FULL(R.layout.setwise_widget, 200f, 110f);

        fun build(context: Context, s: Snapshot): RemoteViews {
            val v = RemoteViews(context.packageName, res)
            v.setTextViewText(R.id.sw_title, s.title)
            if (this != NARROW) v.setTextViewText(R.id.sw_detail, s.detail)
            val startedAt = s.startedAtMs
            if (startedAt != null) {
                // Chronometer counts from a base on the elapsed-realtime clock.
                val base = SystemClock.elapsedRealtime() - (System.currentTimeMillis() - startedAt).coerceAtLeast(0)
                v.setChronometer(R.id.sw_elapsed, base, null, true)
                v.setViewVisibility(R.id.sw_elapsed, View.VISIBLE)
            } else {
                v.setChronometer(R.id.sw_elapsed, SystemClock.elapsedRealtime(), null, false)
                v.setViewVisibility(R.id.sw_elapsed, View.GONE)
            }
            v.setTextViewText(R.id.sw_button, s.button)
            v.setContentDescription(R.id.sw_button, s.buttonDescription)
            v.setContentDescription(android.R.id.background, s.description)
            v.setOnClickPendingIntent(android.R.id.background, launch(context, "open"))
            v.setOnClickPendingIntent(R.id.sw_button, launch(context, "workout"))
            return v
        }

        companion object {
            fun forSize(widthDp: Float, heightDp: Float): Layout = when {
                widthDp < COMPACT.minWidthDp -> NARROW
                heightDp < FULL.minHeightDp -> COMPACT
                else -> FULL
            }

            private fun launch(context: Context, action: String) =
                HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("setwise://widget/$action"),
                )
        }
    }

    /** What the app pushed (see home_widget_snapshot.dart for the keys), with first-run fallbacks. */
    private class Snapshot(
        val title: String,
        val detail: String,
        val button: String,
        val buttonDescription: String,
        val description: String,
        val startedAtMs: Long?,
    ) {
        companion object {
            fun read(context: Context, prefs: SharedPreferences): Snapshot {
                fun get(key: String): String? = try {
                    prefs.getString(key, null)
                } catch (e: ClassCastException) {
                    null
                }
                val active = get("setwise_state") == "active"
                return Snapshot(
                    title = get("setwise_title") ?: context.getString(R.string.widget_empty_title),
                    detail = get("setwise_detail") ?: context.getString(R.string.widget_empty_detail),
                    button = get("setwise_button") ?: context.getString(R.string.widget_start),
                    buttonDescription = get("setwise_button_description")
                        ?: context.getString(R.string.widget_start_description),
                    description = get("setwise_description") ?: context.getString(R.string.widget_open_description),
                    startedAtMs = if (active) get("setwise_started_at")?.toLongOrNull() else null,
                )
            }
        }
    }
}
