package com.polyjoe.diavetito

import android.content.ActivityNotFoundException
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

class BootReceiver : BroadcastReceiver() {
	override fun onReceive(context: Context, intent: Intent) {
		if (intent.action != Intent.ACTION_BOOT_COMPLETED) return

		try {
			context.startActivity(Intent(context, MainActivity::class.java).apply {
				addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
			})
		} catch (error: ActivityNotFoundException) {
			Log.w("DiaVetitoBoot", "Could not open the projection activity after boot", error)
		} catch (error: SecurityException) {
			Log.w("DiaVetitoBoot", "Android refused to open the projection activity after boot", error)
		}
	}
}
