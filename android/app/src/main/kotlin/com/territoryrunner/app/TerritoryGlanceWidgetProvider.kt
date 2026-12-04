package com.territoryrunner.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews

class TerritoryGlanceWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        private const val PREFS_NAME = "territory_glance_widget_prefs"
        private const val KEY_AREA_LABEL = "area_label"
        private const val KEY_STREAK_LABEL = "streak_label"

        fun saveAndRefresh(context: Context, areaLabel: String, streakLabel: String) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            prefs.edit()
                .putString(KEY_AREA_LABEL, areaLabel)
                .putString(KEY_STREAK_LABEL, streakLabel)
                .apply()

            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, TerritoryGlanceWidgetProvider::class.java)
            )
            for (id in ids) {
                updateWidget(context, manager, id)
            }
        }

        private fun updateWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val areaLabel = prefs.getString(KEY_AREA_LABEL, "0 m²") ?: "0 m²"
            val streakLabel = prefs.getString(KEY_STREAK_LABEL, "0d streak · Ready to run")
                ?: "0d streak · Ready to run"

            val views = RemoteViews(context.packageName, R.layout.territory_glance_widget)
            views.setTextViewText(R.id.widget_area, areaLabel)
            views.setTextViewText(R.id.widget_streak, streakLabel)

            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val pendingIntent = PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            views.setOnClickPendingIntent(R.id.widget_cta, pendingIntent)

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
