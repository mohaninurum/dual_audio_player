package com.example.dual_audio_player

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import androidx.annotation.NonNull
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.dual_audio_player/audio"
    private var mediaPlayer1: MediaPlayer? = null
    private var mediaPlayer2: MediaPlayer? = null
    private val PERMISSION_REQUEST_CODE = 100

    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "play" -> {
                    val index = call.argument<Int>("index")
                    val url = call.argument<String>("url")
                    val output = call.argument<String>("output")
                    if (index != null && url != null && output != null) {
                        playAudio(index, url, output, result)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing arguments", null)
                    }
                }
                "stop" -> {
                    val index = call.argument<Int>("index")
                    if (index != null) {
                        stopAudio(index)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index", null)
                    }
                }
                "requestPermissions" -> {
                    requestPermissions()
                    result.success(null)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun requestPermissions() {
        val permissions = mutableListOf(
            Manifest.permission.MODIFY_AUDIO_SETTINGS
        )
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            permissions.add(Manifest.permission.BLUETOOTH_CONNECT)
        }
        
        val permissionsToRequest = permissions.filter {
            ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED
        }

        if (permissionsToRequest.isNotEmpty()) {
            ActivityCompat.requestPermissions(this, permissionsToRequest.toTypedArray(), PERMISSION_REQUEST_CODE)
        }
    }

    private fun playAudio(index: Int, url: String, output: String, result: MethodChannel.Result) {
        val mediaPlayer = if (index == 1) {
            mediaPlayer1?.release()
            MediaPlayer().also { mediaPlayer1 = it }
        } else {
            mediaPlayer2?.release()
            MediaPlayer().also { mediaPlayer2 = it }
        }

        try {
            mediaPlayer.setDataSource(url)
            mediaPlayer.setOnPreparedListener { mp ->
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    val audioManager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
                    val devices = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
                    
                    val targetType = if (output == "bluetooth") {
                        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
                    } else {
                        AudioDeviceInfo.TYPE_BUILTIN_SPEAKER
                    }

                    val device = devices.find { it.type == targetType }
                    if (device != null) {
                        mp.setPreferredDevice(device)
                    } else if (output == "bluetooth") {
                        try {
                            result.error("DEVICE_NOT_FOUND", "Bluetooth device not found or not connected", null)
                        } catch (e: Exception) {}
                        mp.release()
                        if (index == 1) mediaPlayer1 = null else mediaPlayer2 = null
                        return@setOnPreparedListener
                    }
                }
                mp.start()
                try {
                    result.success(null)
                } catch (e: Exception) {}
            }
            mediaPlayer.setOnErrorListener { mp, what, extra ->
                try {
                    result.error("MEDIA_ERROR", "Error playing audio: $what, $extra", null)
                } catch (e: Exception) {}
                true
            }
            mediaPlayer.prepareAsync()
        } catch (e: Exception) {
            result.error("EXCEPTION", e.message, null)
        }
    }

    private fun stopAudio(index: Int) {
        if (index == 1) {
            mediaPlayer1?.stop()
            mediaPlayer1?.release()
            mediaPlayer1 = null
        } else {
            mediaPlayer2?.stop()
            mediaPlayer2?.release()
            mediaPlayer2 = null
        }
    }

    override fun onDestroy() {
        mediaPlayer1?.release()
        mediaPlayer1 = null
        mediaPlayer2?.release()
        mediaPlayer2 = null
        super.onDestroy()
    }
}
