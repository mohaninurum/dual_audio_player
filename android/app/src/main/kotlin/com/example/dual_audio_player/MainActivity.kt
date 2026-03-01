package com.example.dual_audio_player

import android.Manifest
import android.content.ContentUris
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.media.MediaPlayer
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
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
    private var bassBoost1: BassBoost? = null
    private var bassBoost2: BassBoost? = null
    private var equalizer1: Equalizer? = null
    private var equalizer2: Equalizer? = null
    private var isDjMode1: Boolean = false
    private var isDjMode2: Boolean = false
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
                "setDjMode" -> {
                    val index = call.argument<Int>("index")
                    val enabled = call.argument<Boolean>("enabled")
                    if (index != null && enabled != null) {
                        setDjMode(index, enabled)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index or enabled parameter", null)
                    }
                }
                "requestPermissions" -> {
                    requestPermissions()
                    result.success(null)
                }
                "pause" -> {
                    val index = call.argument<Int>("index")
                    if (index != null) {
                        pauseAudio(index)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index", null)
                    }
                }
                "resume" -> {
                    val index = call.argument<Int>("index")
                    if (index != null) {
                        resumeAudio(index)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index", null)
                    }
                }
                "seekTo" -> {
                    val index = call.argument<Int>("index")
                    val position = call.argument<Int>("position")
                    if (index != null && position != null) {
                        seekAudio(index, position)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index or position", null)
                    }
                }
                "getPosition" -> {
                    val index = call.argument<Int>("index")
                    if (index != null) {
                        val pos = getAudioPosition(index)
                        result.success(pos)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index", null)
                    }
                }
                "getDuration" -> {
                    val index = call.argument<Int>("index")
                    if (index != null) {
                        val duration = getAudioDuration(index)
                        result.success(duration)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index", null)
                    }
                }
                "setVolume" -> {
                    val index = call.argument<Int>("index")
                    val volume = call.argument<Double>("volume")
                    if (index != null && volume != null) {
                        setAudioVolume(index, volume.toFloat())
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index or volume", null)
                    }
                }
                "getEqBands" -> {
                    val index = call.argument<Int>("index")
                    if (index != null) {
                        val bands = getEqBands(index)
                        result.success(bands)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index", null)
                    }
                }
                "setEqBandLevel" -> {
                    val index = call.argument<Int>("index")
                    val bandIndex = call.argument<Int>("bandIndex")
                    val level = call.argument<Int>("level")
                    if (index != null && bandIndex != null && level != null) {
                        setEqBandLevelLocal(index, bandIndex, level)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing parameters for setEqBandLevel", null)
                    }
                }
                "setBassBoostMode" -> {
                    val index = call.argument<Int>("index")
                    val mode = call.argument<String>("mode")
                    if (index != null && mode != null) {
                        setBassBoostModeLocal(index, mode)
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENTS", "Missing index or mode", null)
                    }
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
            releaseEffects(1)
            MediaPlayer().also { mediaPlayer1 = it }
        } else {
            mediaPlayer2?.release()
            releaseEffects(2)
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
                        releaseEffects(index)
                        if (index == 1) mediaPlayer1 = null else mediaPlayer2 = null
                        return@setOnPreparedListener
                    }
                }
                
                // Initialize FX
                initEffects(index, mp.audioSessionId)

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

    private fun initEffects(index: Int, audioSessionId: Int) {
        try {
            val bassBoost = BassBoost(0, audioSessionId)
            val equalizer = Equalizer(0, audioSessionId)
            
            if (index == 1) {
                bassBoost1 = bassBoost
                equalizer1 = equalizer
                applyDjModeToEffects(1, isDjMode1)
            } else {
                bassBoost2 = bassBoost
                equalizer2 = equalizer
                applyDjModeToEffects(2, isDjMode2)
            }
        } catch (e: Exception) {
            // Devices might not support AudioFX properly
            e.printStackTrace()
        }
    }

    private fun setDjMode(index: Int, enabled: Boolean) {
        if (index == 1) {
            isDjMode1 = enabled
        } else {
            isDjMode2 = enabled
        }
        applyDjModeToEffects(index, enabled)
    }

    private fun applyDjModeToEffects(index: Int, enabled: Boolean) {
        val bassBoost = if (index == 1) bassBoost1 else bassBoost2
        val equalizer = if (index == 1) equalizer1 else equalizer2
        
        bassBoost?.let {
            it.enabled = enabled
            if (enabled && it.strengthSupported) {
                it.setStrength(1000.toShort()) // Max bass boost
            }
        }

        equalizer?.let {
            it.enabled = enabled
            if (enabled) {
                val numBands = it.numberOfBands
                val lowerBands = numBands / 3
                val upperBands = numBands - (numBands / 3)
                
                for (i in 0 until numBands) {
                    val band = i.toShort()
                    // V-shape EQ curve for deep bass and prominent highs (DJ style)
                    if (i < lowerBands) {
                        it.setBandLevel(band, 1500) // +15dB for bass frequencies
                    } else if (i >= upperBands) {
                        it.setBandLevel(band, 1000) // +10dB for treble frequencies
                    } else {
                        it.setBandLevel(band, -500) // -5dB mid cut
                    }
                }
            } else {
                // Reset to flat
                val numBands = it.numberOfBands
                for (i in 0 until numBands) {
                    it.setBandLevel(i.toShort(), 0)
                }
            }
        }
    }

    private fun releaseEffects(index: Int) {
        if (index == 1) {
            bassBoost1?.release()
            equalizer1?.release()
            bassBoost1 = null
            equalizer1 = null
        } else {
            bassBoost2?.release()
            equalizer2?.release()
            bassBoost2 = null
            equalizer2 = null
        }
    }

    private fun stopAudio(index: Int) {
        if (index == 1) {
            mediaPlayer1?.stop()
            mediaPlayer1?.release()
            mediaPlayer1 = null
            releaseEffects(1)
        } else {
            mediaPlayer2?.stop()
            mediaPlayer2?.release()
            mediaPlayer2 = null
            releaseEffects(2)
        }
    }

    private fun pauseAudio(index: Int) {
        val player = if (index == 1) mediaPlayer1 else mediaPlayer2
        if (player?.isPlaying == true) {
            player.pause()
        }
    }

    private fun resumeAudio(index: Int) {
        val player = if (index == 1) mediaPlayer1 else mediaPlayer2
        if (player != null && !player.isPlaying) {
            player.start()
        }
    }

    private fun seekAudio(index: Int, positionMs: Int) {
        val player = if (index == 1) mediaPlayer1 else mediaPlayer2
        player?.seekTo(positionMs)
    }

    private fun getAudioPosition(index: Int): Int {
        val player = if (index == 1) mediaPlayer1 else mediaPlayer2
        return player?.currentPosition ?: 0
    }

    private fun getAudioDuration(index: Int): Int {
        val player = if (index == 1) mediaPlayer1 else mediaPlayer2
        return player?.duration ?: 0
    }

    private fun setAudioVolume(index: Int, volume: Float) {
        val player = if (index == 1) mediaPlayer1 else mediaPlayer2
        player?.setVolume(volume, volume)
    }

    private fun getEqBands(index: Int): Map<String, Any> {
        val eq = if (index == 1) equalizer1 else equalizer2
        if (eq == null) return emptyMap()

        try {
            val numBands = eq.numberOfBands
            val levelRange = eq.bandLevelRange
            val minLevel = levelRange[0].toInt()
            val maxLevel = levelRange[1].toInt()

            val bands = mutableListOf<Map<String, Any>>()
            for (i in 0 until numBands) {
                val centerFreq = eq.getCenterFreq(i.toShort()) / 1000 // Convert mHz to Hz
                val currentLevel = eq.getBandLevel(i.toShort()).toInt()
                bands.add(mapOf(
                    "index" to i,
                    "centerFrequency" to centerFreq,
                    "level" to currentLevel
                ))
            }

            return mapOf(
                "minLevel" to minLevel,
                "maxLevel" to maxLevel,
                "bands" to bands
            )
        } catch (e: Exception) {
            e.printStackTrace()
            return emptyMap()
        }
    }

    private fun setEqBandLevelLocal(index: Int, bandIndex: Int, level: Int) {
        val eq = if (index == 1) equalizer1 else equalizer2
        try {
            eq?.setBandLevel(bandIndex.toShort(), level.toShort())
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun setBassBoostModeLocal(index: Int, mode: String) {
        val bassBoost = if (index == 1) bassBoost1 else bassBoost2
        try {
            if (bassBoost == null) return
            
            if (!bassBoost.strengthSupported) {
                return
            }

            when (mode.lowercase()) {
                "off" -> {
                    bassBoost.enabled = false
                    bassBoost.setStrength(0.toShort())
                }
                "deep" -> {
                    bassBoost.enabled = true
                    bassBoost.setStrength(500.toShort()) // 50%
                }
                "enhanced" -> {
                    bassBoost.enabled = true
                    bassBoost.setStrength(1000.toShort()) // 100% max
                }
            }
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    override fun onDestroy() {
        mediaPlayer1?.release()
        mediaPlayer1 = null
        releaseEffects(1)
        mediaPlayer2?.release()
        mediaPlayer2 = null
        releaseEffects(2)
        super.onDestroy()
    }
}
