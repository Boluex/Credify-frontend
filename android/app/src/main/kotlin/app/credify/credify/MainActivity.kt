package app.credify.credify

import android.content.Context
import android.content.Intent
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.sqrt

class MainActivity : FlutterActivity(), SensorEventListener {
    private var sensorManager: SensorManager? = null
    private var accelerometer: Sensor? = null
    private var shakeSink: EventChannel.EventSink? = null
    private var deepLinkSink: EventChannel.EventSink? = null
    private var initialDeepLink: String? = null

    private var lastPeakTimeMs: Long = 0L
    private var peakCount: Int = 0
    private var lastTriggerTimeMs: Long = 0L

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        initialDeepLink = extractDeepLink(intent)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        accelerometer = sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "app.credify.credify/shake")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    shakeSink = events
                    registerShakeListener()
                }

                override fun onCancel(arguments: Any?) {
                    shakeSink = null
                    unregisterShakeListener()
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "app.credify.credify/deeplink")
            .setMethodCallHandler { call, result ->
                if (call.method == "getInitialLink") {
                    val link = initialDeepLink
                    initialDeepLink = null
                    result.success(link)
                } else {
                    result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "app.credify.credify/deeplink_events")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    deepLinkSink = events
                }

                override fun onCancel(arguments: Any?) {
                    deepLinkSink = null
                }
            })
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val link = extractDeepLink(intent)
        if (link != null) {
            if (deepLinkSink != null) {
                deepLinkSink?.success(link)
            } else {
                initialDeepLink = link
            }
        }
    }

    private fun extractDeepLink(intent: Intent?): String? {
        if (intent?.action != Intent.ACTION_VIEW) return null
        val data = intent.data ?: return null
        return if (data.scheme == "credify") data.toString() else null
    }

    override fun onResume() {
        super.onResume()
        if (shakeSink != null) registerShakeListener()
    }

    override fun onPause() {
        unregisterShakeListener()
        super.onPause()
    }

    private fun registerShakeListener() {
        val accel = accelerometer ?: return
        sensorManager?.unregisterListener(this)
        sensorManager?.registerListener(this, accel, SensorManager.SENSOR_DELAY_UI)
    }

    private fun unregisterShakeListener() {
        sensorManager?.unregisterListener(this)
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val values = event?.values ?: return
        val gX = values[0] / SensorManager.GRAVITY_EARTH
        val gY = values[1] / SensorManager.GRAVITY_EARTH
        val gZ = values[2] / SensorManager.GRAVITY_EARTH
        val gForce = sqrt(gX * gX + gY * gY + gZ * gZ)
        if (gForce < 2.35f) return

        val now = System.currentTimeMillis()
        if (now - lastTriggerTimeMs < 1800L) return
        if (now - lastPeakTimeMs > 650L) {
            peakCount = 0
        }
        lastPeakTimeMs = now
        peakCount += 1
        if (peakCount >= 2) {
            peakCount = 0
            lastTriggerTimeMs = now
            shakeSink?.success(true)
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit
}
