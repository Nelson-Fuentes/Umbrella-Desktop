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

  void setOnSelected(void Function(String? payload)? callback) {}

  void clearOnSelected(void Function(String? payload) callback) {}
}

class LocalSystemNotifier implements SystemNotifier {
  LocalSystemNotifier({
    this._onSelected,
    LinuxFlutterLocalNotificationsPlugin Function()? createPlugin,
  }) : _createPlugin = createPlugin ?? LinuxFlutterLocalNotificationsPlugin.new;

  void Function(String? payload)? _onSelected;
  final LinuxFlutterLocalNotificationsPlugin Function() _createPlugin;
  Future<LinuxFlutterLocalNotificationsPlugin>? _initFuture;

  @override
  void setOnSelected(void Function(String? payload)? callback) {
    _onSelected = callback;
  }

  @override
  void clearOnSelected(void Function(String? payload) callback) {
    if (identical(_onSelected, callback)) {
      _onSelected = null;
    }
  }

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
          _onSelected?.call(response.payload);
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
