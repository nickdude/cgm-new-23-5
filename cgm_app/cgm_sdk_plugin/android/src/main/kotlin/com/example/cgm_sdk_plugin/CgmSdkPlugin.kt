package com.example.cgm_sdk_plugin

import android.app.Application
import android.bluetooth.le.ScanResult
import android.content.Context
import androidx.annotation.NonNull
import com.eaglenos.blehealth.callback.*
import com.eaglenos.blehealth.cgm.CgmDeviceManager
import com.eaglenos.blehealth.cgm.CgmPermissionHelper
import com.eaglenos.blehealth.entity.*
import com.eaglenos.blehealth.heartbeat.CgmHeartbeatCallback
import com.eaglenos.blehealth.heartbeat.CgmHeartbeatTimerUtil
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result

/** CgmSdkPlugin */
class CgmSdkPlugin :
    FlutterPlugin,
    MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private lateinit var applicationContext: Context
    private var permissionHelper: CgmPermissionHelper? = null
    private var eventSink: EventChannel.EventSink? = null

    override fun onAttachedToEngine(@NonNull flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "cgm_sdk_plugin")
        channel.setMethodCallHandler(this)

        eventChannel = EventChannel(flutterPluginBinding.binaryMessenger, "cgm_sdk_plugin_events")
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })

        applicationContext = flutterPluginBinding.applicationContext
    }

    override fun onMethodCall(@NonNull call: MethodCall, @NonNull result: Result) {
        when (call.method) {
            "getPlatformVersion" -> {
                result.success("Android ${android.os.Build.VERSION.RELEASE}")
            }
            "init" -> {
                initSDK()
                result.success(null)
            }
            "auth" -> {
                val appId = call.argument<String>("appId")
                val appSecret = call.argument<String>("appSecret")
                if (appId != null && appSecret != null) {
                    auth(appId, appSecret, result)
                } else {
                    result.error("INVALID_ARGUMENTS", "appId and appSecret required", null)
                }
            }
            "requestPermissions" -> {
                requestPermissions(result)
            }
            "startScan" -> {
                startScan(result)
            }
            "stopScan" -> {
                stopScan()
                result.success(null)
            }
            "connect" -> {
                val sn = call.argument<String>("sn")
                if (sn != null) {
                    connect(sn, result)
                } else {
                    result.error("INVALID_ARGUMENTS", "sn required", null)
                }
            }
            "disconnect" -> {
                disconnect()
                result.success(null)
            }
            "isConnected" -> {
                result.success(isConnected())
            }
            "getHistory" -> {
                val sn = call.argument<String>("sn")
                val startIndex = call.argument<Int>("startIndex") ?: 0
                if (sn != null) {
                    getHistory(sn, startIndex, result)
                } else {
                    result.error("INVALID_ARGUMENTS", "sn required", null)
                }
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    private fun initSDK() {
        CgmDeviceManager.getInstance().init(applicationContext as Application)
        setupCallbacks()
    }

    private fun auth(appId: String, appSecret: String, result: Result) {
        CgmDeviceManager.getInstance().authCert(appId, appSecret, object : CgmAuthCallback {
            override fun onSuccess() {
                result.success(true)
            }

            override fun onError(error: CgmError) {
                result.success(false)
            }
        })
    }

    private fun requestPermissions(result: Result) {
        // Permissions should be handled in Flutter app
        result.error("NOT_SUPPORTED", "Permissions must be requested in Flutter app", null)
    }

    private fun startScan(result: Result) {
        CgmDeviceManager.getInstance().startScanBluetooth(object : CgmScanCallback {
            override fun onScanResult(callbackType: Int, resultScan: ScanResult) {
                // Send scan result to Flutter
                val data = mapOf(
                    "type" to "scanResult",
                    "deviceName" to (resultScan.device.name ?: ""),
                    "deviceAddress" to resultScan.device.address,
                    "rssi" to resultScan.rssi
                )
                eventSink?.success(data)
            }

            override fun onScanFailed(errorCode: Int, message: String) {
                val data = mapOf(
                    "type" to "scanFailed",
                    "errorCode" to errorCode,
                    "message" to message
                )
                eventSink?.success(data)
            }
        })
        result.success(null)
    }

    private fun stopScan() {
        CgmDeviceManager.getInstance().stopScanBluetooth()
    }

    private fun connect(sn: String, result: Result) {
        CgmDeviceManager.getInstance().connectTargetAndStartScan(sn, false, object : CgmConnectCallback {
            override fun onDeviceDisconnected() {
                val data = mapOf("type" to "disconnected")
                eventSink?.success(data)
            }

            override fun onSuccess() {
                result.success(true)
            }

            override fun onFailure(error: CgmError) {
                result.success(false)
            }
        })
    }

    private fun disconnect() {
        CgmDeviceManager.getInstance().disconnectDevice()
    }

    private fun isConnected(): Boolean {
        return CgmDeviceManager.getInstance().isConnected
    }

    private fun getHistory(sn: String, startIndex: Int, result: Result) {
        CgmDeviceManager.getInstance().getHistoryFromIndexStart(sn, startIndex, object : CgmSyncHistoryCallback {
            override fun onSyncHistorySuccess(bloodSugarData: List<CgmBloodSugar>) {
                val data = bloodSugarData.map { bs ->
                    mapOf(
                        "originalBloodSugar" to bs.originalBloodSugar,
                        "processedBloodSugar" to bs.processedBloodSugar,
                        "createTime" to bs.createTime,
                        "timeOffset" to bs.timeOffset,
                        "trend" to bs.trend
                    )
                }
                result.success(data)
            }

            override fun onSyncHistoryFailed(error: CgmError) {
                result.error("SYNC_FAILED", error.message, null)
            }
        })
    }

    private fun setupCallbacks() {
        CgmDeviceManager.getInstance().setCgmDeviceStateInfoCallback(object : CgmDeviceStateInfoCallback {
            override fun onFailed(error: CgmError) {
                val data = mapOf(
                    "type" to "error",
                    "error" to error.message
                )
                eventSink?.success(data)
            }

            override fun onGlucoseDataWithErrorReceived(
                isAbandoned: Boolean,
                isErrorShow: Boolean,
                abnormalStates: List<DeviceAbnormalState>,
                bloodSugars: List<CgmBloodSugar>
            ) {
                val data = mapOf(
                    "type" to "glucoseData",
                    "isAbandoned" to isAbandoned,
                    "isErrorShow" to isErrorShow,
                    "abnormalStates" to abnormalStates.map { it.name },
                    "bloodSugars" to bloodSugars.map { bs ->
                        mapOf(
                            "originalBloodSugar" to bs.originalBloodSugar,
                            "processedBloodSugar" to bs.processedBloodSugar,
                            "createTime" to bs.createTime,
                            "timeOffset" to bs.timeOffset,
                            "trend" to bs.trend
                        )
                    }
                )
                eventSink?.success(data)
            }

            override fun onDeviceInfoReceived(cgmDeviceInfo: CgmDeviceInfo) {
                val data = mapOf(
                    "type" to "deviceInfo",
                    "firmwareVersion" to cgmDeviceInfo.firmwareVersion,
                    "measurementInterval" to cgmDeviceInfo.measurementInterval,
                    "isPreheating" to cgmDeviceInfo.isPreheating,
                    "isInUse" to cgmDeviceInfo.isInUse,
                    "isExpired" to cgmDeviceInfo.isExpired
                )
                eventSink?.success(data)
            }
        })

        CgmDeviceManager.getInstance().setCgmDeviceDataSyncProgressCallback { progress ->
            val data = mapOf(
                "type" to "syncProgress",
                "progress" to progress
            )
            eventSink?.success(data)
        }
    }

    override fun onDetachedFromEngine(@NonNull binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        eventChannel.setStreamHandler(null)
    }
}
