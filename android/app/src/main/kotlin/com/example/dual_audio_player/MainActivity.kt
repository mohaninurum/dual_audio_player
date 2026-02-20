package com.example.dual_audio_player

import android.Manifest
import android.content.ContentUris
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.MediaPlayer
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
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
                "getAudioFiles" -> {
                    val audioFiles = getAudioFiles()
                    result.success(audioFiles)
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
        
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            permissions.add(Manifest.permission.READ_MEDIA_AUDIO)
        } else {
            permissions.add(Manifest.permission.READ_EXTERNAL_STORAGE)
        }
        
        val permissionsToRequest = permissions.filter {
            ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED
        }

        if (permissionsToRequest.isNotEmpty()) {
            ActivityCompat.requestPermissions(this, permissionsToRequest.toTypedArray(), PERMISSION_REQUEST_CODE)
        }
    }

    private fun getAudioFiles(): List<Map<String, String>> {
        val audioList = mutableListOf<Map<String, String>>()
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.DISPLAY_NAME,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.DATA
        )

        val cursor = contentResolver.query(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
            projection,
            null,
            null,
            null
        )

        cursor?.use {
            val idColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val nameColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)
            val artistColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val dataColumn = it.getColumnIndexOrThrow(MediaStore.Audio.Media.DATA)

            while (it.moveToNext()) {
                val id = it.getLong(idColumn)
                val name = it.getString(nameColumn)
                val artist = it.getString(artistColumn)
                val data = it.getString(dataColumn)

                val contentUri: Uri = ContentUris.withAppendedId(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI,
                    id
                )

                audioList.add(mapOf(
                    "id" to id.toString(),
                    "name" to name,
                    "artist" to artist,
                    "path" to data,
                    "uri" to contentUri.toString()
                ))
            }
        }
        return audioList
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
            if (url.startsWith("content://")) {
                mediaPlayer.setDataSource(this, Uri.parse(url))
            } else {
                mediaPlayer.setDataSource(url)
            }
            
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
