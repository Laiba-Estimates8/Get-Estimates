package app.getestimates.hw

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
}
