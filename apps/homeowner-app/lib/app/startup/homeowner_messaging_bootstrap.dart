import 'package:app/features/messaging/data/repositories/homeowner_messaging_center.dart';

void ensureHomeownerMessagingStarted() {
  HomeownerMessagingCenter.instance.ensureStarted();
}
