import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:window_manager/window_manager.dart';

abstract class SystemNotifier {
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  });
}

class LocalSystemNotifier implements SystemNotifier {
  LocalSystemNotifier({
    this.onSelected,
    LinuxFlutterLocalNotificationsPlugin Function()? createPlugin,
  }) : _createPlugin = createPlugin ?? LinuxFlutterLocalNotificationsPlugin.new;

  final void Function(String? payload)? onSelected;
  final LinuxFlutterLocalNotificationsPlugin Function() _createPlugin;
  Future<LinuxFlutterLocalNotificationsPlugin>? _initFuture;

  Future<LinuxFlutterLocalNotificationsPlugin> _ensureInitialized() {
    return _initFuture ??= _initialize().catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      _initFuture = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<LinuxFlutterLocalNotificationsPlugin> _initialize() async {
    // The Linux plugin marks itself initialized before its async setup ends.
    final plugin = _createPlugin();
    final initialized = await plugin.initialize(
      settings: const LinuxInitializationSettings(defaultActionName: 'Abrir'),
      onDidReceiveNotificationResponse: (response) async {
        try {
          onSelected?.call(response.payload);
        } catch (error) {
          debugPrint('Error al abrir la sesión desde la notificación: $error');
        }
        try {
          await windowManager.show();
          await windowManager.focus();
        } catch (error) {
          debugPrint(
            'Error al mostrar la ventana desde la notificación: $error',
          );
        }
      },
    );
    if (initialized != true) {
      throw StateError('La inicialización de notificaciones falló');
    }
    return plugin;
  }

  @override
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!Platform.isLinux) return;
    try {
      final plugin = await _ensureInitialized();
      await plugin.show(
        id: (payload ?? '').hashCode & 0x7fffffff,
        title: title,
        body: body,
        notificationDetails: const LinuxNotificationDetails(),
        payload: payload,
      );
    } catch (error) {
      debugPrint('Error al mostrar la notificación: $error');
    }
  }
}
