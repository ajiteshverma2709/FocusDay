package com.local.focusday

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import kotlin.concurrent.thread
import kotlin.math.PI
import kotlin.math.min
import kotlin.math.sin

class AmbientAudioEngine(private val context: Context) {
    private var audioTrack: AudioTrack? = null
    private var synthThread: Thread? = null
    @Volatile private var isRunning = false
    @Volatile private var volume: Float = 0.45f

    private var mediaPlayer: MediaPlayer? = null
    private var currentSound: AmbientSound = AmbientSound.OFF

    fun configure(sound: AmbientSound, volume: Float, customAudioUri: String?) {
        this.volume = volume.coerceIn(0f, 1f)
        if (currentSound == sound && sound != AmbientSound.CUSTOM_AUDIO) {
            setVolume(this.volume)
            return
        }

        stopAll()
        currentSound = sound

        when (sound) {
            AmbientSound.OFF -> Unit
            AmbientSound.CUSTOM_AUDIO -> {
                if (!customAudioUri.isNullOrBlank()) {
                    runCatching {
                        val player = MediaPlayer().apply {
                            setDataSource(context, Uri.parse(customAudioUri))
                            isLooping = true
                            setVolume(this@AmbientAudioEngine.volume, this@AmbientAudioEngine.volume)
                            prepare()
                            start()
                        }
                        mediaPlayer = player
                    }
                }
            }
            AmbientSound.LOFI_PAD,
            AmbientSound.SOFT_RAIN,
            AmbientSound.BROWN_NOISE,
            AmbientSound.FOREST_BREEZE -> startSynthesized(sound)
        }
    }

    fun setVolume(volume: Float) {
        this.volume = volume.coerceIn(0f, 1f)
        audioTrack?.setVolume(this.volume)
        mediaPlayer?.setVolume(this.volume, this.volume)
    }

    fun stopAll() {
        isRunning = false
        synthThread?.interrupt()
        synthThread = null

        runCatching { audioTrack?.stop() }
        runCatching { audioTrack?.release() }
        audioTrack = null

        runCatching { mediaPlayer?.stop() }
        runCatching { mediaPlayer?.release() }
        mediaPlayer = null
    }

    fun playCompletionChime() {
        runCatching {
            val uri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            val r = RingtoneManager.getRingtone(context, uri)
            r?.play()
        }
    }

    private fun startSynthesized(sound: AmbientSound) {
        val sampleRate = 44100
        val minBuf = AudioTrack.getMinBufferSize(
            sampleRate,
            AudioFormat.CHANNEL_OUT_MONO,
            AudioFormat.ENCODING_PCM_16BIT
        ).coerceAtLeast(4096)

        val track = AudioTrack.Builder()
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_MEDIA)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            .setAudioFormat(
                AudioFormat.Builder()
                    .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                    .setSampleRate(sampleRate)
                    .setChannelMask(AudioFormat.CHANNEL_OUT_MONO)
                    .build()
            )
            .setBufferSizeInBytes(minBuf)
            .setTransferMode(AudioTrack.MODE_STREAM)
            .build()

        track.setVolume(volume)
        track.play()
        audioTrack = track
        isRunning = true

        synthThread = thread(start = true, isDaemon = true) {
            val chunk = ShortArray(1024)
            var sampleIdx = 0L
            var brownState = 0f
            var lpState = 0f
            var rainDropEnv = 0f
            var rng = 0x123456789ABCDEFL

            fun nextWhite(): Float {
                rng = rng xor (rng ushr 12)
                rng = rng xor (rng shl 25)
                rng = rng xor (rng ushr 27)
                val v = rng * 0x2545F4914F6CDD1DL
                val norm = ((v and 0xFFFFFFL).toFloat() / 0xFFFFFFL.toFloat())
                return norm * 2f - 1f
            }

            while (isRunning) {
                for (i in chunk.indices) {
                    val t = sampleIdx.toFloat() / sampleRate.toFloat()
                    val sample = when (sound) {
                        AmbientSound.BROWN_NOISE -> {
                            val w = nextWhite()
                            brownState = (brownState + 0.02f * w) / 1.02f
                            brownState * 1.8f
                        }
                        AmbientSound.SOFT_RAIN -> {
                            val w = nextWhite()
                            lpState += 0.09f * (w - lpState)
                            if ((sampleIdx % 2300L) == 0L && nextWhite() > 0.45f) {
                                rainDropEnv = 0.25f
                            }
                            rainDropEnv *= 0.996f
                            (lpState * 0.42f) + (w * rainDropEnv * 0.35f)
                        }
                        AmbientSound.FOREST_BREEZE -> {
                            val w = nextWhite()
                            val mod = 0.45f + 0.35f * sin(2f * PI.toFloat() * 0.12f * t)
                            lpState += 0.035f * (w - lpState)
                            lpState * mod * 1.2f
                        }
                        AmbientSound.LOFI_PAD -> {
                            val chordIdx = (t / 4f).toInt() % 4
                            val chords = arrayOf(
                                floatArrayOf(261.63f, 329.63f, 392.00f, 493.88f),
                                floatArrayOf(220.00f, 261.63f, 329.63f, 392.00f),
                                floatArrayOf(174.61f, 220.00f, 261.63f, 329.63f),
                                floatArrayOf(196.00f, 246.94f, 293.66f, 329.63f)
                            )
                            val freqs = chords[chordIdx]
                            val localT = t % 4f
                            val env = min(1f, localT / 0.6f) * min(1f, (4f - localT) / 0.6f)
                            var mix = 0f
                            for (j in freqs.indices) {
                                val f = freqs[j]
                                val detune = 1f + (j - 1.5f) * 0.0015f
                                mix += sin(2f * PI.toFloat() * f * detune * t) * 0.14f
                                mix += sin(2f * PI.toFloat() * (f * 0.5f) * t) * 0.06f
                            }
                            (mix * env * 0.55f) + (nextWhite() * 0.004f)
                        }
                        AmbientSound.OFF, AmbientSound.CUSTOM_AUDIO -> 0f
                    }
                    val clamped = (sample.coerceIn(-1f, 1f) * Short.MAX_VALUE).toInt().toShort()
                    chunk[i] = clamped
                    sampleIdx++
                }
                if (!isRunning) break
                track.write(chunk, 0, chunk.size)
            }
        }
    }
}
