package org.ashlynn.m311wireless

import android.Manifest
import android.app.Activity
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.net.wifi.p2p.WifiP2pManager
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.ParcelUuid
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.bluetooth.le.AdvertiseCallback
import android.bluetooth.le.AdvertiseData
import android.bluetooth.le.AdvertiseSettings
import android.bluetooth.le.BluetoothLeAdvertiser
import android.bluetooth.le.BluetoothLeScanner
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import android.widget.Toast
import java.io.File
import java.io.FileWriter
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID
import java.util.concurrent.atomic.AtomicBoolean
import kotlin.math.PI

class MainActivity : Activity(), SensorEventListener {
    companion object {
        private val SERVICE_UUID: UUID = UUID.fromString("7a3b1c20-4d55-4e11-9a20-311000000001")
        private const val REQUEST_PERMISSIONS = 311
        private const val REQUEST_CREATE_CSV = 312
    }

    private lateinit var status: TextView
    private lateinit var environmentInput: EditText
    private lateinit var distanceInput: EditText
    private lateinit var obstructionInput: EditText
    private lateinit var sessionId: String
    private lateinit var outputFile: File
    private val running = AtomicBoolean(false)
    private val fileLock = Any()
    private var azimuth = Double.NaN
    private var pitch = Double.NaN
    private var roll = Double.NaN
    private var sensorManager: SensorManager? = null
    private var bluetoothAdapter: BluetoothAdapter? = null
    private var scanner: BluetoothLeScanner? = null
    private var advertiser: BluetoothLeAdvertiser? = null
    private var wifiManager: WifiP2pManager? = null
    private var wifiChannel: WifiP2pManager.Channel? = null
    private var wifiReceiver: BroadcastReceiver? = null
    private var scanCallback: ScanCallback? = null
    private var advertiseCallback: AdvertiseCallback? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        sessionId = UUID.randomUUID().toString()
        val dir = getExternalFilesDir(Environment.DIRECTORY_DOCUMENTS) ?: filesDir
        if (!dir.exists()) dir.mkdirs()
        outputFile = File(dir, "ashlynn_m311_" + sessionId + ".csv")
        outputFile.writeText("timestamp_utc,session_id,event,rssi_dbm,tx_power_dbm,azimuth_deg,pitch_deg,roll_deg,distance_m,obstruction,environment,detail\n")

        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val btManager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
        bluetoothAdapter = btManager.adapter
        scanner = bluetoothAdapter?.bluetoothLeScanner
        advertiser = bluetoothAdapter?.bluetoothLeAdvertiser
        wifiManager = getSystemService(Context.WIFI_P2P_SERVICE) as WifiP2pManager
        wifiChannel = wifiManager?.initialize(this, mainLooper, null)

        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(24, 24, 24, 24)
        }
        status = TextView(this).apply { text = "Ashlynn M-311 Wireless Collector\nSession: " + sessionId }
        environmentInput = EditText(this).apply { hint = "Environment (e.g. room A / hallway)" }
        distanceInput = EditText(this).apply { hint = "Approximate phone separation in metres (optional)"; inputType = 8194 }
        obstructionInput = EditText(this).apply { hint = "Obstruction (e.g. clear / wall / body)" }
        val startButton = Button(this).apply { text = "Start BLE measurement" }
        val stopButton = Button(this).apply { text = "Stop measurement" }
        val wifiButton = Button(this).apply { text = "Discover Wi-Fi Direct peers" }
        val exportButton = Button(this).apply { text = "Share CSV file" }
        root.addView(status)
        root.addView(environmentInput)
        root.addView(distanceInput)
        root.addView(obstructionInput)
        root.addView(startButton)
        root.addView(stopButton)
        root.addView(wifiButton)
        root.addView(exportButton)
        val scroll = ScrollView(this)
        scroll.addView(root)
        setContentView(scroll)

        startButton.setOnClickListener { ensurePermissionsAndStart() }
        stopButton.setOnClickListener { stopMeasurement() }
        wifiButton.setOnClickListener { discoverWifiDirectPeers() }
        exportButton.setOnClickListener { shareCsv() }
        registerWifiReceiver()
        status.append("\nCSV: " + outputFile.absolutePath)
    }

    private fun requiredPermissions(): Array<String> {
        val permissions = mutableListOf<String>()
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            permissions.add(Manifest.permission.BLUETOOTH_SCAN)
            permissions.add(Manifest.permission.BLUETOOTH_ADVERTISE)
            permissions.add(Manifest.permission.BLUETOOTH_CONNECT)
        } else {
            permissions.add(Manifest.permission.ACCESS_FINE_LOCATION)
        }
        if (Build.VERSION.SDK_INT in 31..32) permissions.add(Manifest.permission.ACCESS_FINE_LOCATION)
        if (Build.VERSION.SDK_INT >= 33) permissions.add(Manifest.permission.NEARBY_WIFI_DEVICES)
        return permissions.toTypedArray()
    }

    private fun ensurePermissionsAndStart() {
        val missing = requiredPermissions().filter {
            checkSelfPermission(it) != PackageManager.PERMISSION_GRANTED
        }
        if (missing.isNotEmpty()) {
            requestPermissions(missing.toTypedArray(), REQUEST_PERMISSIONS)
        } else {
            startMeasurement()
        }
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_PERMISSIONS) {
            if (grantResults.isNotEmpty() && grantResults.all { it == PackageManager.PERMISSION_GRANTED }) {
                startMeasurement()
            } else {
                status.text = "Required nearby-device permissions were not granted."
            }
        }
    }

    private fun startMeasurement() {
        if (running.getAndSet(true)) return
        val adapter = bluetoothAdapter
        if (adapter == null || !adapter.isEnabled) {
            running.set(false)
            status.text = "Bluetooth is unavailable or switched off."
            return
        }
        scanner = adapter.bluetoothLeScanner
        advertiser = adapter.bluetoothLeAdvertiser
        if (scanner == null) {
            running.set(false)
            status.text = "BLE scanning is unavailable on this device."
            return
        }
        startSensors()
        startAdvertising()
        startScanning()
        logRow("SESSION_START", detail = "BLE scan and advertisement started")
        status.text = "Measuring. Both phones should press Start.\nSession: " + sessionId + "\nCSV: " + outputFile.absolutePath
    }

    private fun startSensors() {
        val rotation = sensorManager?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (rotation != null) sensorManager?.registerListener(this, rotation, SensorManager.SENSOR_DELAY_GAME)
    }

    private fun startAdvertising() {
        val adv = advertiser ?: return
        val settings = AdvertiseSettings.Builder()
            .setAdvertiseMode(AdvertiseSettings.ADVERTISE_MODE_LOW_LATENCY)
            .setTxPowerLevel(AdvertiseSettings.ADVERTISE_TX_POWER_MEDIUM)
            .setConnectable(false)
            .build()
        val data = AdvertiseData.Builder()
            .addServiceUuid(ParcelUuid(SERVICE_UUID))
            .setIncludeDeviceName(false)
            .build()
        advertiseCallback = object : AdvertiseCallback() {
            override fun onStartSuccess(settingsInEffect: AdvertiseSettings) {
                logRow("ADVERTISE_STARTED", detail = "Service UUID beacon active")
            }
            override fun onStartFailure(errorCode: Int) {
                logRow("ADVERTISE_FAILED", detail = "errorCode=" + errorCode)
                status.append("\nBLE advertising failed: " + errorCode)
            }
        }
        try {
            adv.startAdvertising(settings, data, advertiseCallback)
        } catch (e: SecurityException) {
            logRow("ADVERTISE_ERROR", detail = e.message ?: "permission error")
        }
    }

    private fun startScanning() {
        val filter = ScanFilter.Builder().setServiceUuid(ParcelUuid(SERVICE_UUID)).build()
        val settings = ScanSettings.Builder()
            .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
            .build()
        scanCallback = object : ScanCallback() {
            override fun onScanResult(callbackType: Int, result: ScanResult) {
                val tx = result.scanRecord?.txPowerLevel ?: Int.MIN_VALUE
                logRow(
                    event = "BLE_BEACON",
                    rssi = result.rssi,
                    txPower = if (tx == Int.MIN_VALUE) null else tx,
                    detail = "service_uuid_match"
                )
            }
            override fun onScanFailed(errorCode: Int) {
                logRow("SCAN_FAILED", detail = "errorCode=" + errorCode)
                status.append("\nBLE scan failed: " + errorCode)
            }
        }
        try {
            scanner?.startScan(listOf(filter), settings, scanCallback)
        } catch (e: SecurityException) {
            running.set(false)
            logRow("SCAN_ERROR", detail = e.message ?: "permission error")
        }
    }

    private fun stopMeasurement() {
        if (!running.getAndSet(false)) return
        try {
            scanCallback?.let { scanner?.stopScan(it) }
            advertiseCallback?.let { advertiser?.stopAdvertising(it) }
        } catch (_: SecurityException) {
            logRow("STOP_PERMISSION_ERROR", detail = "Bluetooth permission changed")
        }
        sensorManager?.unregisterListener(this)
        logRow("SESSION_STOP", detail = "Measurement stopped")
        status.text = "Stopped. CSV: " + outputFile.absolutePath
    }

    private fun discoverWifiDirectPeers() {
        val manager = wifiManager ?: return
        val channel = wifiChannel ?: return
        try {
            manager.discoverPeers(channel, object : WifiP2pManager.ActionListener {
                override fun onSuccess() {
                    logRow("WIFI_DIRECT_DISCOVERY_STARTED", detail = "Peer discovery requested")
                    status.append("\nWi-Fi Direct discovery started.")
                }
                override fun onFailure(reason: Int) {
                    logRow("WIFI_DIRECT_DISCOVERY_FAILED", detail = "reason=" + reason)
                    status.append("\nWi-Fi Direct discovery failed: " + reason)
                }
            })
        } catch (e: SecurityException) {
            status.append("\nWi-Fi Direct permission required: " + (e.message ?: "denied"))
        }
    }

    private fun registerWifiReceiver() {
        val manager = wifiManager ?: return
        val channel = wifiChannel ?: return
        wifiReceiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context?, intent: Intent?) {
                if (intent?.action == WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION) {
                    try {
                        manager.requestPeers(channel) { peers ->
                            logRow("WIFI_DIRECT_PEERS", detail = "peer_count=" + peers.deviceList.size)
                            status.append("\nWi-Fi Direct peers discovered: " + peers.deviceList.size)
                        }
                    } catch (e: SecurityException) {
                        logRow("WIFI_DIRECT_PEER_ERROR", detail = e.message ?: "permission error")
                    }
                }
            }
        }
        val filter = IntentFilter(WifiP2pManager.WIFI_P2P_PEERS_CHANGED_ACTION)
        if (Build.VERSION.SDK_INT >= 33) registerReceiver(wifiReceiver, filter, Context.RECEIVER_NOT_EXPORTED)
        else registerReceiver(wifiReceiver, filter)
    }

    override fun onSensorChanged(event: SensorEvent) {
        if (!running.get() || event.sensor.type != Sensor.TYPE_ROTATION_VECTOR) return
        val matrix = FloatArray(9)
        val orientation = FloatArray(3)
        SensorManager.getRotationMatrixFromVector(matrix, event.values)
        SensorManager.getOrientation(matrix, orientation)
        azimuth = Math.toDegrees(orientation[0].toDouble())
        pitch = Math.toDegrees(orientation[1].toDouble())
        roll = Math.toDegrees(orientation[2].toDouble())
        logRow("ORIENTATION", detail = "rotation_vector")
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) = Unit

    private fun logRow(
        event: String,
        rssi: Int? = null,
        txPower: Int? = null,
        detail: String = ""
    ) {
        val stamp = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US).format(Date())
        val distance = distanceInput.text.toString().trim()
        val obstruction = obstructionInput.text.toString().trim()
        val environment = environmentInput.text.toString().trim()
        val values = listOf(
            stamp, sessionId, event, rssi?.toString() ?: "", txPower?.toString() ?: "",
            azimuth.toString(), pitch.toString(), roll.toString(), distance, obstruction, environment, detail
        )
        val line = values.joinToString(",") { csvEscape(it) } + "\n"
        synchronized(fileLock) {
            try {
                FileWriter(outputFile, true).use { it.write(line) }
            } catch (e: Exception) {
                runOnUiThread { status.text = "CSV write error: " + (e.message ?: "unknown") }
            }
        }
    }

    private fun csvEscape(value: String): String {
        return "\"" + value.replace("\"", "\"\"") + "\""
    }

    private fun shareCsv() {
        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "text/csv"
            putExtra(Intent.EXTRA_TITLE, outputFile.name)
        }
        startActivityForResult(intent, REQUEST_CREATE_CSV)
    }

    @Deprecated("Use the document picker result to export the CSV")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_CREATE_CSV && resultCode == RESULT_OK) {
            val destination = data?.data ?: return
            try {
                contentResolver.openOutputStream(destination)?.use { output ->
                    outputFile.inputStream().use { input -> input.copyTo(output) }
                }
                Toast.makeText(this, "CSV exported", Toast.LENGTH_SHORT).show()
            } catch (e: Exception) {
                Toast.makeText(this, "CSV export failed: " + (e.message ?: "unknown"), Toast.LENGTH_LONG).show()
            }
        }
    }
    override fun onDestroy() {
        stopMeasurement()
        wifiReceiver?.let {
            try { unregisterReceiver(it) } catch (_: Exception) { }
        }
        super.onDestroy()
    }
}
