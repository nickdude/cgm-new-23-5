package com.eaglenos.receive.international

import android.bluetooth.le.ScanResult
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import com.eaglenos.blehealth.callback.*
import com.eaglenos.blehealth.cgm.CgmDeviceManager
import com.eaglenos.blehealth.cgm.CgmPermissionHelper
import com.eaglenos.blehealth.entity.*
import java.security.SecureRandom
import java.security.cert.X509Certificate
import java.util.concurrent.atomic.AtomicBoolean
import javax.net.ssl.*

class MainActivity : FlutterFragmentActivity() {
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private lateinit var cgmPermissionHelper: CgmPermissionHelper
    private var eventSink: EventChannel.EventSink? = null
    private var lastScanResult: ScanResult? = null
    private var currentSn: String = ""

    init {
        // Disable SSL certificate validation for development
        disableSSLCertificateValidation()
    }

    private fun disableSSLCertificateValidation() {
        try {
            val trustAllCerts = arrayOf<TrustManager>(object : X509TrustManager {
                override fun checkClientTrusted(chain: Array<X509Certificate>, authType: String) {}
                override fun checkServerTrusted(chain: Array<X509Certificate>, authType: String) {}
                override fun getAcceptedIssuers(): Array<X509Certificate> = arrayOf()
            })

            val sc = SSLContext.getInstance("SSL")
            sc.init(null, trustAllCerts, SecureRandom())
            HttpsURLConnection.setDefaultSSLSocketFactory(sc.socketFactory)
            HttpsURLConnection.setDefaultHostnameVerifier { _, _ -> true }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cgm_sdk")
        methodChannel.setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }

        eventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, "cgm_sdk_events")
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })

        cgmPermissionHelper = CgmPermissionHelper(this)
        setupCallbacks()
    }

    private fun handleMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "init" -> {
                // Already initialized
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
            "requestIgnoreBatteryOptimization" -> {
                requestIgnoreBatteryOptimization(result)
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
            "checkAuthorized" -> {
                result.success(CgmDeviceManager.getInstance().checkAuthorized())
            }
            else -> {
                result.notImplemented()
            }
        }
    }

    private fun auth(appId: String, appSecret: String, result: MethodChannel.Result) {
        CgmDeviceManager.getInstance().authCert(appId, appSecret, object : CgmAuthCallback {
            override fun onSuccess() {
                result.success(true)
            }

            override fun onError(error: CgmError) {
                result.error("AUTH_FAILED", error.message, null)
            }
        })
    }

    private fun requestPermissions(result: MethodChannel.Result) {
        cgmPermissionHelper.requestBleAndBackgroundPermission(object : CgmPermissionCallback {
            override fun onAllGranted() {
                requestIgnoreBatteryOptimization(null)
                result.success(true)
            }

            override fun onDenied() {
                result.success(false)
            }

            override fun onPermanentlyDenied() {
                result.success(false)
            }
        })
    }

    private fun requestIgnoreBatteryOptimization(result: MethodChannel.Result?) {
        cgmPermissionHelper.requestIgnoreBatteryOptimization(object : CgmPermissionCallback {
            override fun onAllGranted() {
                result?.success(true)
            }

            override fun onDenied() {
                result?.success(false)
            }

            override fun onPermanentlyDenied() {
                result?.success(false)
            }
        })
    }

    private fun startScan(result: MethodChannel.Result) {
        CgmDeviceManager.getInstance().startScanBluetooth(object : CgmScanCallback {
            override fun onScanResult(callbackType: Int, resultScan: ScanResult) {
                lastScanResult = resultScan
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
                result.error("SCAN_FAILED", message, null)
            }
        })
        result.success(null)
    }

    private fun stopScan() {
        CgmDeviceManager.getInstance().stopScanBluetooth()
    }

    private fun getHistory(sn: String, startIndex: Int, result: MethodChannel.Result) {
        CgmDeviceManager.getInstance().getHistoryFromIndexStart(sn, startIndex, object : CgmSyncHistoryCallback {
            override fun onSyncHistorySuccess(bloodSugarData: List<CgmBloodSugar>) {
                val data = bloodSugarData.map { bloodSugar ->
                    mapOf(
                        "originalBloodSugar" to bloodSugar.originalBloodSugar,
                        "processedBloodSugar" to bloodSugar.processedBloodSugar,
                        "createTime" to bloodSugar.createTime,
                        "timeOffset" to bloodSugar.timeOffset,
                        "trend" to bloodSugar.trend
                    )
                }
                result.success(data)
            }

            override fun onSyncHistoryFailed(error: CgmError) {
                result.error("SYNC_FAILED", error.message, null)
            }
        })
    }

    private fun connect(sn: String, result: MethodChannel.Result) {
        currentSn = sn
        val replied = AtomicBoolean(false)

        fun replyOnce(block: () -> Unit) {
            if (replied.compareAndSet(false, true)) {
                block()
            }
        }

        val scanResult = lastScanResult
        if (scanResult != null) {
            CgmDeviceManager.getInstance().connectTargetDevice(scanResult, sn, false, object : CgmConnectCallback {
                override fun onDeviceDisconnected() {
                    val data = mapOf("type" to "disconnected")
                    eventSink?.success(data)
                }

                override fun onSuccess() {
                    eventSink?.success(mapOf("type" to "connected", "sn" to sn))
                    CgmDeviceManager.getInstance().stopScanBluetooth()
                    replyOnce { result.success(true) }
                }

                override fun onFailure(error: CgmError) {
                    eventSink?.success(mapOf("type" to "error", "error" to error.message, "sn" to sn))
                    replyOnce { result.success(false) }
                }
            })
            return
        }

        CgmDeviceManager.getInstance().connectTargetAndStartScan(sn, false, object : CgmConnectCallback {
            override fun onDeviceDisconnected() {
                val data = mapOf("type" to "disconnected")
                eventSink?.success(data)
            }

            override fun onSuccess() {
                eventSink?.success(mapOf("type" to "connected", "sn" to sn))
                CgmDeviceManager.getInstance().stopScanBluetooth()
                replyOnce { result.success(true) }
            }

            override fun onFailure(error: CgmError) {
                eventSink?.success(mapOf("type" to "error", "error" to error.message, "sn" to sn))
                replyOnce { result.success(false) }
            }
        })
    }

    private fun disconnect() {
        CgmDeviceManager.getInstance().disconnectDevice()
    }

    private fun isConnected(): Boolean {
        return CgmDeviceManager.getInstance().isConnected
    }

    private fun setupCallbacks() {
        CgmDeviceManager.getInstance().setCgmDeviceStateInfoCallback(object : CgmDeviceStateInfoCallback {
            override fun onFailed(error: CgmError) {
                eventSink?.success(mapOf("type" to "error", "error" to error.message))
            }

            override fun onGlucoseDataWithErrorReceived(
                isAbandoned: Boolean,
                isErrorShow: Boolean,
                abnormalStates: List<DeviceAbnormalState>?,
                bloodSugars: List<CgmBloodSugar>?
            ) {
                eventSink?.success(mapOf(
                    "type" to "glucoseData",
                    "isAbandoned" to isAbandoned,
                    "isErrorShow" to isErrorShow,
                    "abnormalStates" to (abnormalStates?.map { it.name } ?: emptyList<String>()),
                    "bloodSugars" to (bloodSugars?.map { bloodSugar ->
                        mapOf(
                            "originalBloodSugar" to bloodSugar.originalBloodSugar,
                            "processedBloodSugar" to bloodSugar.processedBloodSugar,
                            "createTime" to bloodSugar.createTime,
                            "timeOffset" to bloodSugar.timeOffset,
                            "trend" to bloodSugar.trend
                        )
                    } ?: emptyList<Map<String, Any?>>())
                ))
            }

            override fun onDeviceInfoReceived(cgmDeviceInfo: CgmDeviceInfo) {
                eventSink?.success(mapOf(
                    "type" to "deviceInfo",
                    "sn" to currentSn,
                    "timeOffset" to cgmDeviceInfo.timeOffset,
                    "deviceActivateTimestamp" to cgmDeviceInfo.deviceActivateTimestamp
                ))
            }
        })

        CgmDeviceManager.getInstance().setCgmLogCallback { msg ->
            eventSink?.success(mapOf("type" to "log", "message" to msg))
        }

        CgmDeviceManager.getInstance().setCgmBindStepCallback { step ->
            eventSink?.success(mapOf("type" to "bindStep", "step" to step.name))
        }

        CgmDeviceManager.getInstance().setCgmDeviceDataSyncProgressCallback { progress ->
            eventSink?.success(mapOf("type" to "syncProgress", "progress" to progress))
        }

    }
}
