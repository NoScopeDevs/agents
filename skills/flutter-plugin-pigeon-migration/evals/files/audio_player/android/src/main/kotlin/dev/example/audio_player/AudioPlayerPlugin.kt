package dev.example.audio_player

import android.media.MediaPlayer
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.UUID

class AudioPlayerPlugin : FlutterPlugin {
  private lateinit var globalChannel: MethodChannel
  private val players = mutableMapOf<String, Player>()

  override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    val messenger = binding.binaryMessenger
    globalChannel = MethodChannel(messenger, "dev.example/audio_player")
    globalChannel.setMethodCallHandler { call, result ->
      when (call.method) {
        "create" -> {
          val id = UUID.randomUUID().toString()
          players[id] = Player(id, messenger) { players.remove(id) }
          result.success(id)
        }
        else -> result.notImplemented()
      }
    }
  }

  override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
    globalChannel.setMethodCallHandler(null)
    players.values.toList().forEach { it.release() }
    players.clear()
  }
}

class Player(
  id: String,
  messenger: BinaryMessenger,
  private val onDisposed: () -> Unit,
) {
  private val channel = MethodChannel(messenger, "dev.example/audio_player/$id")
  private val mediaPlayer = MediaPlayer()

  init {
    mediaPlayer.setOnCompletionListener { channel.invokeMethod("onCompleted", null) }
    mediaPlayer.setOnErrorListener { _, what, extra ->
      channel.invokeMethod(
        "onError",
        mapOf("code" to "PLAYBACK_FAILED", "message" to "what=$what extra=$extra"),
      )
      true
    }
    channel.setMethodCallHandler { call, result ->
      when (call.method) {
        "load" -> {
          val url = call.argument<String>("url")
          if (url.isNullOrBlank()) {
            result.error("INVALID_URL", "url must not be empty", null)
            return@setMethodCallHandler
          }
          mediaPlayer.reset()
          mediaPlayer.setDataSource(url)
          mediaPlayer.prepare()
          result.success(null)
        }
        "play" -> { mediaPlayer.start(); result.success(null) }
        "pause" -> { mediaPlayer.pause(); result.success(null) }
        "seek" -> {
          val positionMs = call.argument<Int>("positionMs") ?: 0
          mediaPlayer.seekTo(positionMs)
          result.success(null)
        }
        "getPosition" -> result.success(mediaPlayer.currentPosition)
        "dispose" -> {
          release()
          onDisposed()
          result.success(null)
        }
        else -> result.notImplemented()
      }
    }
  }

  fun release() {
    channel.setMethodCallHandler(null)
    mediaPlayer.release()
  }
}
