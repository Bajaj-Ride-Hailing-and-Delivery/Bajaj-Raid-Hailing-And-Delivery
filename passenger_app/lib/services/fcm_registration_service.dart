import 'dart:async';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import '../pages/trip_chat_page.dart';
import 'api_service.dart';

class FcmRegistrationService {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  static StreamSubscription<String>? _tokenRefreshSubscription;
  static StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
  static StreamSubscription<RemoteMessage>? _openedMessageSubscription;
  static bool _messageHandlersRegistered = false;

  static Future<void> initialize() async {
    final messaging = FirebaseMessaging.instance;
    try {
      final settings = await messaging.requestPermission();
      if (settings.authorizationStatus == AuthorizationStatus.denied) {
        log('Push notification permission was denied.');
      }

      _tokenRefreshSubscription ??=
          messaging.onTokenRefresh.listen(_registerTokenSafely);
      if (!_messageHandlersRegistered) {
        messaging.getInitialMessage().then(
              (message) => _handleRemoteMessage(message, openChat: true),
            );
        _foregroundMessageSubscription ??=
            FirebaseMessaging.onMessage.listen(_handleRemoteMessage);
        _openedMessageSubscription ??=
            FirebaseMessaging.onMessageOpenedApp.listen(
          (message) => _handleRemoteMessage(message, openChat: true),
        );
        _messageHandlersRegistered = true;
      }

      final token = await messaging.getToken();
      if (token != null) {
        await _registerTokenSafely(token);
      }
    } catch (error, stackTrace) {
      log('Could not initialize push notifications: $error',
          stackTrace: stackTrace);
    }
  }

  static Future<void> _registerTokenSafely(String token) async {
    try {
      final response = await ApiService.registerFcmToken(token);
      if (response['statusCode'] != 201) {
        log('FCM token registration failed: ${response['data']}');
      }
    } catch (error, stackTrace) {
      log('FCM token registration failed: $error', stackTrace: stackTrace);
    }
  }

  static void _handleRemoteMessage(
    RemoteMessage? message, {
    bool openChat = false,
  }) {
    if (message?.data['type'] != 'trip_chat_message') return;
    final tripId = message?.data['trip_id'];
    if (tripId == null) return;

    final navigator = navigatorKey.currentState;
    if (openChat) {
      if (navigator == null || !navigator.mounted) return;
      unawaited(
        navigator.push(
          MaterialPageRoute(
            builder: (_) => TripChatPage(tripId: tripId.toString()),
          ),
        ),
      );
      return;
    }

    final context = navigatorKey.currentContext;
    if (context == null || !context.mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          message?.notification?.body ?? 'New message in your trip chat.',
        ),
      ),
    );
  }
}
