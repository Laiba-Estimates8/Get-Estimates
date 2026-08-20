package app.getestimates.hw

import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.Build
import android.util.Log
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {
  private val capabilityChannel = "get_estimates/device_capabilities"

  override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
    super.configureFlutterEngine(flutterEngine)
    MethodChannel(flutterEngine.dartExecutor.binaryMessenger, capabilityChannel)
      .setMethodCallHandler { call, result ->
        if (call.method == "isArCoreSupported") {
          // V2111 exposes camera APIs but the bundled AR object channel is unstable.
          val supportsAr = packageManager.hasSystemFeature("android.hardware.camera.ar")
          result.success(supportsAr && Build.MODEL != "V2111")
        } else {
          result.notImplemented()
        }
      }
  }

  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    // Unify with Flutter [SystemUiMode.edgeToEdge]: allow drawing behind the nav bar
    // so the scene fills to the bottom instead of a default grey system inset band.
    WindowCompat.setDecorFitsSystemWindows(window, false)
    logIntent("onCreate", intent)
  }

  /// [launchMode] is singleTop - returning from Phone Auth / reCAPTCHA delivers a new
  /// [Intent] via [onNewIntent]. Without forwarding it to [setIntent], [getIntent] keeps
  /// the MAIN/LAUNCHER intent and the Firebase SDK never sees the reCAPTCHA redirect,
  /// which surfaces as "reCAPTCHA token is missing".
  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)
    logIntent("onNewIntent", intent)
    setIntent(intent)
    logIntent("afterSetIntent", getIntent())
  }

  private fun logIntent(phase: String, intent: Intent?) {
    if (intent == null) {
      Log.i("MainActivity", "[$phase] intent=null")
      return
    }
    Log.i(
      "MainActivity",
      buildString {
        append("[$phase] action=")
        append(intent.action)
        append(" data=")
        append(redactUri(intent.data))
        append(" categories=")
        append(intent.categories?.joinToString(prefix = "[", postfix = "]") ?: "[]")
        append(" flags=")
        append(intent.flags)
        append(" extras=")
        append(intent.extras?.keySet()?.joinToString(prefix = "[", postfix = "]") ?: "[]")
      },
    )
  }

  private fun redactUri(uri: Uri?): String {
    if (uri == null) return "null"
    val queryNames = uri.queryParameterNames
    if (queryNames.isEmpty()) return uri.toString()
    val builder = uri.buildUpon().clearQuery()
    queryNames.forEach { key ->
      builder.appendQueryParameter(key, "[redacted]")
    }
    return builder.build().toString()
  }
}
