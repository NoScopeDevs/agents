package dev.example.step_counter

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel

class StepCounterPlugin : FlutterPlugin {
  private lateinit var eventChannel: EventChannel

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    val sensorManager =
      binding.applicationContext.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    StepCounterApi.setUp(binding.binaryMessenger, StepCounterApiImpl(sensorManager))

    eventChannel = EventChannel(binding.binaryMessenger, "dev.example/step_counter/steps")
    eventChannel.setStreamHandler(StepsStreamHandler(sensorManager))
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    StepCounterApi.setUp(binding.binaryMessenger, null)
    eventChannel.setStreamHandler(null)
  }
}

class StepCounterApiImpl(private val sensorManager: SensorManager) : StepCounterApi {
  override fun isAvailable(): Boolean =
    sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER) != null

  override fun getStepsToday(): Long = StepStore.stepsToday
}

class StepsStreamHandler(private val sensorManager: SensorManager) :
  EventChannel.StreamHandler, SensorEventListener {
  private var sink: EventChannel.EventSink? = null
  private var baseline: Float? = null

  override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
    sink = events
    val sensor = sensorManager.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
    if (sensor == null) {
      events.success(mapOf("type" to "error", "message" to "No step counter sensor"))
      return
    }
    sensorManager.registerListener(this, sensor, SensorManager.SENSOR_DELAY_NORMAL)
  }

  override fun onCancel(arguments: Any?) {
    sensorManager.unregisterListener(this)
    sink = null
    baseline = null
  }

  override fun onSensorChanged(event: SensorEvent) {
    val total = event.values[0]
    val start = baseline ?: total.also { baseline = it }
    sink?.success(mapOf("type" to "steps", "count" to (total - start).toInt()))
  }

  override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}

object StepStore {
  var stepsToday: Long = 0
}
