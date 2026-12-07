package io.github.garyjeong.roulette

import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** 핀이 딸깍판을 칠 때 나는 짧은 소리. Dart가 "roulette/click" 으로 볼륨(0~1)을 보내면 한 번 튼다. */
class MainActivity : FlutterActivity() {
    private var pool: SoundPool? = null
    private var click = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        pool = SoundPool.Builder().setMaxStreams(4).setAudioAttributes(attrs).build().also {
            click = it.load(this, R.raw.click, 1)
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "roulette/click").setMethodCallHandler { call, result ->
            val volume = (call.arguments as? Double)?.toFloat() ?: 0.3f
            pool?.play(click, volume, volume, 1, 0, 1f)
            result.success(null)
        }
    }

    override fun onDestroy() {
        pool?.release()
        pool = null
        super.onDestroy()
    }
}
