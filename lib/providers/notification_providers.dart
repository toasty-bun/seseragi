import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/local_notification_service.dart';
import '../services/notification_service.dart';
import '../services/web_notification_service.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  if (kIsWeb) return WebNotificationService();
  return LocalNotificationService();
});
