package com.polyjoe.diavetito

import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import eu.diatar.diagnostics.DiagnosticFileSaver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
	private val diagnosticFileSaver = DiagnosticFileSaver(this)

	companion object {
		private const val SYSTEM_CHANNEL = "com.polyjoe.diavetito/system"
	}

	override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
		super.configureFlutterEngine(flutterEngine)
		diagnosticFileSaver.register(flutterEngine.dartExecutor.binaryMessenger)
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SYSTEM_CHANNEL)
			.setMethodCallHandler { call, result ->
				when (call.method) {
				"isTv" -> result.success(
					packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
						!packageManager.hasSystemFeature(PackageManager.FEATURE_TOUCHSCREEN)
				)
					"requestShutdown" -> result.success(requestShutdown())
					else -> result.notImplemented()
				}
			}
		val bootReceiver = ComponentName(this, BootReceiver::class.java)
		MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "diatar/autostart")
			.setMethodCallHandler { call, result ->
				when (call.method) {
					"getStatus" -> result.success(autostartStatus(bootReceiver))
					"setEnabled" -> {
						val enabled = call.arguments as? Boolean
						if (enabled == null) {
							result.error("invalid_autostart_argument", null, null)
						} else {
							packageManager.setComponentEnabledSetting(
								bootReceiver,
								if (enabled) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
								else PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
								PackageManager.DONT_KILL_APP
							)
							result.success(autostartStatus(bootReceiver))
						}
					}
					else -> result.notImplemented()
				}
			}
	}

	override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
		super.onActivityResult(requestCode, resultCode, data)
		diagnosticFileSaver.onActivityResult(requestCode, resultCode, data)
	}

	private fun autostartStatus(bootReceiver: ComponentName): String =
		if (packageManager.getComponentEnabledSetting(bootReceiver) ==
			PackageManager.COMPONENT_ENABLED_STATE_ENABLED) "enabled" else "disabled"

	private fun requestShutdown(): Boolean {
		return try {
			val intent = Intent("android.intent.action.ACTION_REQUEST_SHUTDOWN").apply {
				putExtra("android.intent.extra.KEY_CONFIRM", false)
				addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
			}
			startActivity(intent)
			true
		} catch (_: Exception) {
			false
		}
	}
}
