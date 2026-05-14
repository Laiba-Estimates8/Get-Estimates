import FirebaseAuth
import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
  /// Phone Auth reCAPTCHA returns via custom URL schemes; UIScene receives them here.
  /// Without forwarding to Firebase, the OAuth callback never completes and Flutter can
  /// cold-reset to Splash.
  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    for context in URLContexts {
      _ = Auth.auth().canHandle(context.url)
    }
    super.scene(scene, openURLContexts: URLContexts)
  }
}
