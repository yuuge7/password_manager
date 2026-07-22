package com.example.ethereal_vault

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Home-screen widget for Ethereal Vault.
 *
 * It NEVER displays any vault content — only two buttons that launch the app:
 *   - "Open Vault" -> etherealvault://open      (normal launch, goes to unlock)
 *   - "Generate"   -> etherealvault://generate  (opens the password generator)
 *
 * The launching URI is delivered to Flutter by the home_widget plugin via
 * HomeWidget.initiallyLaunchedFromHomeWidget() / HomeWidget.widgetClicked.
 */
class EtherealVaultWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.ethereal_vault_widget).apply {
                val openIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("etherealvault://open"),
                )
                setOnClickPendingIntent(R.id.widget_title, openIntent)
                setOnClickPendingIntent(R.id.widget_open_button, openIntent)

                val generateIntent = HomeWidgetLaunchIntent.getActivity(
                    context,
                    MainActivity::class.java,
                    Uri.parse("etherealvault://generate"),
                )
                setOnClickPendingIntent(R.id.widget_generate_button, generateIntent)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
