package app.getestimates.hw

import android.content.Intent
import android.os.Bundle
import androidx.core.view.WindowCompat
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity() {
  override fun onCreate(savedInstanceState: Bundle?) {
    super.onCreate(savedInstanceState)
    // Unify with Flutter [SystemUiMode.edgeToEdge]: allow drawing behind the nav bar
    // so the scene fills to the bottom instead of a default grey system inset band.
    WindowCompat.setDecorFitsSystemWindows(window, false)
  }

  /// [launchMode] is singleTop — returning from Phone Auth / reCAPTCHA delivers a new
  /// [Intent] via [onNewIntent]. Without forwarding it to [setIntent], [getIntent] keeps
  /// the MAIN/LAUNCHER intent and the Firebase SDK never sees the reCAPTCHA redirect,
  /// which surfaces as “reCAPTCHA token is missing”.
  override fun onNewIntent(intent: Intent) {
    super.onNewIntent(intent)
    setIntent(intent)
  }
}
