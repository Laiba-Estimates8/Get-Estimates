/// Lets [HomeOwnerMainShell] scroll the home tab back to the top (6 category
/// chips + hero) when the user taps **Home** while already on that tab.
abstract final class HomeTabReselectScroll {
  static void Function()? _scrollToTop;

  static void registerHandler(void Function() fn) {
    _scrollToTop = fn;
  }

  static void clearHandler() {
    _scrollToTop = null;
  }

  static void scrollHomeToTop() {
    _scrollToTop?.call();
  }
}
