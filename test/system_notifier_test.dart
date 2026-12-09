import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:umbrella_desktop/shared/system_notifier.dart';

class _Notifications extends LinuxFlutterLocalNotificationsPlugin {
  _Notifications({this.fail = false});

  final bool fail;
  final ids = <int>[];

  @override
  Future<bool?> initialize({
    required LinuxInitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
  }) async {
    if (fail) throw StateError('Initialization failed');
    return true;
  }

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    LinuxNotificationDetails? notificationDetails,
    String? payload,
  }) async {
    ids.add(id);
  }
}

void main() {
  test(
    'retries initialization and reuses the notification ID for a session',
    () async {
      final failed = _Notifications(fail: true);
      final ready = _Notifications();
      var attempts = 0;
      final notifier = LocalSystemNotifier(
        createPlugin: () => attempts++ == 0 ? failed : ready,
      );
      const sessionId = 'session-1';

      for (var index = 0; index < 3; index++) {
        await notifier.show(
          title: 'Umbrella',
          body: 'Done',
          payload: sessionId,
        );
      }

      final id = sessionId.hashCode & 0x7fffffff;
      expect(attempts, 2);
      expect(failed.ids, isEmpty);
      expect(ready.ids, [id, id]);
    },
    skip: !Platform.isLinux,
  );
}
