import 'dart:async'; // AG_FIX4
import 'dart:io';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../features/booking/data/notifications_repository.dart';
import 'repair_push.dart';

// Platform-specific Firebase options
FirebaseOptions get _firebaseOptions {
  if (Platform.isIOS) {
    return const FirebaseOptions(
      apiKey: 'AIzaSyAgP6PPNmSaKrMTqKzUyXEMCj5dgNYbccg',
      appId: '1:900012233834:ios:4629598ec7e97a335ae613',
      messagingSenderId: '900012233834',
      projectId: 'ag-service-afe64', // AG_IOS1: тот же проект, что у Android и сервера
      storageBucket: 'ag-service-afe64.firebasestorage.app',
      iosBundleId: 'com.avtogrom.mobile',
    );
  }
  return const FirebaseOptions(
    apiKey: 'AIzaSyCy5MG2GLQl3I9M02IV36QN4Kq_wANaeIY',
    appId: '1:900012233834:android:5253549fe6fd66e85ae613',
    messagingSenderId: '900012233834',
    projectId: 'ag-service-afe64',
    storageBucket: 'ag-service-afe64.firebasestorage.app',
  );
}

// Background message handler
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: _firebaseOptions);
  print('Handling background message: ${message.messageId}');
}

class NotificationsService {
  NotificationsService(this._repo) { instance = this; }
  final NotificationsRepository _repo;
  // AG_PUSHDIAG1: диагностика push (долгое нажатие на «Версия» в профиле)
  static NotificationsService? instance;
  static final Map<String, String> diag = {};
  String? get fcmToken => _fcmToken;

  String? _fcmToken;

  Future<void> init() async {
    try {
      // 1. Initialize Firebase Core
      await Firebase.initializeApp(options: _firebaseOptions).timeout(const Duration(seconds: 8)); // AG_FIX4

      // 2. Set background message handler
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    } catch (e) {
      debugPrint('[Notifications Service] Firebase init failed: $e');
      return;
    }
    // AG_FIX4: всё остальное — в фоне, чтобы запуск приложения никогда не ждал Google-сервисы
    unawaited(_finishInit());
  }

  Future<void> _finishInit() async {
    try {
      // 3. Request permissions (crucial for iOS)
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      print('User granted permission: ${settings.authorizationStatus}');
      diag['Разрешение'] = settings.authorizationStatus.name;

      // 4. Retrieve FCM token
      // AG_IOSPUSH1: на iPhone FCM-токен выдаётся только после APNs-токена — ждём его и повторяем
      for (var i = 0; i < 20 && _fcmToken == null; i++) {
        try {
          if (!kIsWeb && Platform.isIOS) {
            final apns = await messaging.getAPNSToken();
            diag['APNs-токен'] = apns == null ? 'нет (попытка ${i + 1})' : 'есть';
            if (apns == null) {
              await Future.delayed(const Duration(seconds: 3));
              continue;
            }
          }
          _fcmToken = await messaging.getToken().timeout(const Duration(seconds: 20)); // AG_FIX4
        } catch (e) {
          debugPrint('[Notifications Service] getToken retry $i: $e');
          diag['Ошибка токена'] = '$e';
          await Future.delayed(const Duration(seconds: 3));
        }
      }
      diag['FCM-токен'] = _fcmToken == null ? 'нет' : 'есть';
      if (_repo.hasToken) unawaited(registerDeviceToken()); // AG_FIX4
      print('[Notifications Service] FCM Token: $_fcmToken');

      // 5. Set up foreground presentation options
      await FirebaseMessaging.instance.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      // 6. Listen for token refresh
      FirebaseMessaging.instance.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        registerDeviceToken();
      });

    } catch (e) {
      debugPrint('[Notifications Service] push setup failed: $e'); // AG_FIX4
      diag['Ошибка настройки'] = '$e';
    }
  }

  // Register token to backend
  Future<void> registerDeviceToken() async {
    if (_fcmToken == null) { diag['Сервер'] = 'нет FCM-токена'; return; }
    RepairPush.sync();
    try {
      final platform = kIsWeb
          ? 'web'
          : Platform.isIOS
              ? 'ios'
              : 'android';

      await _repo.registerToken(_fcmToken!, platform);
      print('[Notifications Service] Token registered successfully on backend.');
      diag['Сервер'] = 'токен сохранён ${DateTime.now().toString().substring(11, 19)}';
    } catch (e) {
      diag['Сервер'] = 'ошибка: $e';
      print('[Notifications Service] Failed to register token: $e');
    }
  }

  // Unregister token from backend (on logout)
  Future<void> unregisterDeviceToken() async {
    if (_fcmToken == null) return;
    await RepairPush.unregister();
    try {
      await _repo.unregisterToken(_fcmToken!);
      print('[Notifications Service] Token unregistered successfully from backend.');
    } catch (e) {
      print('[Notifications Service] Failed to unregister token: $e');
    }
  }
}
