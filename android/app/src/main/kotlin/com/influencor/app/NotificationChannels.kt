package com.influencor.app

import android.Manifest
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * One channel per event, because Android ties the sound to the channel.
 *
 * The ids are shared with the server (`InfluencorChannel` in push-provider.ts of
 * the poma-original project) and equal the sound's file name in res/raw (built
 * by tools/make_notification_sounds.py). Android keeps the sound a channel was
 * created with: a new sound needs a new id, here and on the server.
 */
object NotificationChannels {
    private class Event(val id: String, val title: Int, val sound: Int)

    private val events = listOf(
        Event("influencor_commande", R.string.channel_order, R.raw.influencor_commande),
        Event("influencor_validee", R.string.channel_sale, R.raw.influencor_validee),
        Event("influencor_retrait", R.string.channel_withdrawal, R.raw.influencor_retrait),
        Event("influencor_attention", R.string.channel_cancelled, R.raw.influencor_attention),
        Event("influencor_info", R.string.channel_other, R.raw.influencor_info),
    )
    private val fallback = events.last()

    /** Safe to repeat: an existing channel only gets its name updated. */
    fun create(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        // The single channel of earlier versions, with the phone's own sound.
        manager.deleteNotificationChannel("poma-notifications")
        val usage = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        manager.createNotificationChannels(events.map { event ->
            NotificationChannel(
                event.id, context.getString(event.title), NotificationManager.IMPORTANCE_HIGH
            ).apply {
                setSound(soundUri(context, event), usage)
                enableVibration(true)
            }
        })
    }

    /**
     * Shows a push received while the app is open: Android displays nothing by
     * itself in that case. A tap opens [link] as any reseller link.
     */
    fun show(context: Context, id: String?, tag: String?, title: String, body: String?, link: String?) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) !=
            PackageManager.PERMISSION_GRANTED
        ) return
        val event = events.firstOrNull { it.id == id } ?: fallback
        val intent = Intent(context, MainActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP)
        if (link != null) intent.setAction(Intent.ACTION_VIEW).setData(Uri.parse(link))
        val key = tag ?: title
        val notification = NotificationCompat.Builder(context, event.id)
            .setSmallIcon(R.drawable.ic_stat_influencor)
            .setColor(context.getColor(R.color.ic_launcher_background))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setAutoCancel(true)
            // Before Android 8, the sound and priority belong to the notification.
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setSound(soundUri(context, event))
            .setContentIntent(
                PendingIntent.getActivity(
                    context, key.hashCode(), intent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
            )
            .build()
        NotificationManagerCompat.from(context).notify(key, 0, notification)
    }

    /**
     * By name, not by number: Android stores this address with the channel, and
     * the numbers change from one version of the app to the next.
     */
    private fun soundUri(context: Context, event: Event): Uri = Uri.parse(
        "${ContentResolver.SCHEME_ANDROID_RESOURCE}://${context.packageName}/raw/" +
            context.resources.getResourceEntryName(event.sound)
    )
}
