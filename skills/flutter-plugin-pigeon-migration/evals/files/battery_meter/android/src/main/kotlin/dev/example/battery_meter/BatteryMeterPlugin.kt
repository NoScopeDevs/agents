package dev.example.battery_meter

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class BatteryMeterPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
  private lateinit var channel: MethodChannel
  private lateinit var context: Context
  private var lowPowerThreshold = 20
  private val handler = Handler(Looper.getMainLooper())

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    context = binding.applicationContext
    channel = MethodChannel(binding.binaryMessenger, "dev.example/battery_meter")
    channel.setMethodCallHandler(this)
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    channel.setMethodCallHandler(null)
  }

  override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
    when (call.method) {
      "getBatteryLevel" -> result.success(readLevel())
      "getBatteryInfo" -> {
        val intent = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        if (intent == null) {
          result.error("UNAVAILABLE", "Battery status unavailable", null)
          return
        }
        val status = intent.getIntExtra(BatteryManager.EXTRA_STATUS, -1)
        val state = when (status) {
          BatteryManager.BATTERY_STATUS_CHARGING -> "charging"
          BatteryManager.BATTERY_STATUS_DISCHARGING -> "discharging"
          BatteryManager.BATTERY_STATUS_FULL -> "full"
          else -> "unknown"
        }
        val tenths = intent.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Int.MIN_VALUE)
        result.success(
          mapOf(
            "level" to readLevel(),
            "state" to state,
            "temperature" to if (tenths == Int.MIN_VALUE) null else tenths / 10.0,
          )
        )
      }
      "setLowPowerThreshold" -> {
        val percent = call.argument<Int>("percent")
        if (percent == null || percent !in 0..100) {
          result.error("INVALID_ARGUMENT", "percent must be between 0 and 100", percent)
          return
        }
        lowPowerThreshold = percent
        result.success(null)
      }
      "measureDrain" -> {
        val durationMs = call.argument<Int>("durationMs") ?: 0
        val start = readLevel()
        handler.postDelayed({
          val drained = start - readLevel()
          result.success(drained * 3_600_000.0 / durationMs)
        }, durationMs.toLong())
      }
      else -> result.notImplemented()
    }
  }

  private fun readLevel(): Int {
    val manager = context.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
    return manager.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
  }
}
