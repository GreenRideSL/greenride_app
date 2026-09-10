import 'package:flutter/foundation.dart';

/// Owns progression; widgets and route navigation remain in the view.
class OnboardingController extends ChangeNotifier {
  OnboardingController({required this.pageCount}) : assert(pageCount > 0);

  final int pageCount;
  int _currentIndex = 0;

  int get currentIndex => _currentIndex;
  bool get isFirstPage => _currentIndex == 0;
  bool get isLastPage => _currentIndex == pageCount - 1;

  void next() {
    if (isLastPage) return;
    _currentIndex++;
    notifyListeners();
  }

  void previous() {
    if (isFirstPage) return;
    _currentIndex--;
    notifyListeners();
  }
}
