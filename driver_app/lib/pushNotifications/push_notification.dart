import 'dart:async';
import 'dart:developer';

import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_notification_channel/flutter_notification_channel.dart';
import 'package:flutter_notification_channel/notification_importance.dart';
import '../global/global.dart';
import '../main.dart';
import '../models/trip_details.dart';
import '../pages/chat/trip_chat_page.dart';
import '../pages/newTrip/new_trip_page.dart';
import '../services/api_service.dart';
import '../widgets/notification_dialog.dart';

class PushNotificationSystem {
  FirebaseMessaging firebaseCloudMessaging = FirebaseMessaging.instance;
  static StreamSubscription<String>? _tokenRefreshSubscription;

  Future<String?> generateDeviceRegistrationToken() async {
    try {
      await firebaseCloudMessaging.requestPermission();
      final deviceRecognitionToken = await firebaseCloudMessaging.getToken();
      if (deviceRecognitionToken != null) {
        await _registerFcmToken(deviceRecognitionToken);
        await _updateRealtimeDatabaseToken(deviceRecognitionToken);
      }

      _tokenRefreshSubscription ??=
          firebaseCloudMessaging.onTokenRefresh.listen(_updateToken);

      await firebaseCloudMessaging.subscribeToTopic('drivers');
      await firebaseCloudMessaging.subscribeToTopic('users');
      return deviceRecognitionToken;
    } catch (error, stackTrace) {
      log('Could not initialize driver push notifications: $error',
          stackTrace: stackTrace);
      return null;
    }
  }

  Future<void> _updateToken(String token) async {
    try {
      await _registerFcmToken(token);
      await _updateRealtimeDatabaseToken(token);
    } catch (error, stackTrace) {
      log('Could not update driver push token: $error', stackTrace: stackTrace);
    }
  }

  Future<void> _updateRealtimeDatabaseToken(String token) async {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    if (firebaseUser == null) return;
    await FirebaseDatabase.instance
        .ref()
        .child('drivers')
        .child(firebaseUser.uid)
        .child('deviceToken')
        .set(token);
  }

  Future<void> _registerFcmToken(String token) async {
    final response = await ApiService.registerFcmToken(token);
    if (response['statusCode'] != 201) {
      log('FCM token registration failed: ${response['data']}');
    }
  }

  startListeningForNewNotification() async {
    var result = await FlutterNotificationChannel().registerNotificationChannel(
      description: 'Debre Markos Smart Taxi Trip Alerts',
      id: 'smartTaxiChannel',
      importance: NotificationImportance.IMPORTANCE_HIGH,
      name: 'Smart Taxi Alerts',
    );

    log('\nNotification Channel Result: $result');

    //Terminated
    FirebaseMessaging.instance.getInitialMessage().then((messageRemote) {
      handleRemoteMessage(messageRemote, openChat: true);
    });
    //Foreground
    FirebaseMessaging.onMessage.listen((RemoteMessage? messageRemote) {
      handleRemoteMessage(messageRemote);
    });

    //Background
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage? messageRemote) {
      handleRemoteMessage(messageRemote, openChat: true);
    });
  }

  void handleRemoteMessage(
    RemoteMessage? message, {
    bool openChat = false,
  }) {
    if (message == null) return;
    final currentContext = navigatorKey.currentContext;
    if (currentContext == null || !currentContext.mounted) return;

    if (message.data['type'] == 'scheduled_trip_notice') {
      final messenger = ScaffoldMessenger.maybeOf(currentContext);
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            message.notification?.body ??
                'A scheduled trip nearby will be available 15 minutes before pickup.',
          ),
        ),
      );
      return;
    }

    final tripId = message.data['trip_id'] ?? message.data['tripID'];
    if (message.data['type'] == 'trip_chat_message') {
      if (tripId == null) return;
      if (openChat) {
        final navigator = navigatorKey.currentState;
        if (navigator == null || !navigator.mounted) return;
        unawaited(
          navigator.push(
            MaterialPageRoute(
              builder: (_) => TripChatPage(tripId: tripId.toString()),
            ),
          ),
        );
      } else {
        ScaffoldMessenger.maybeOf(currentContext)?.showSnackBar(
          SnackBar(
            content: Text(
              message.notification?.body ?? 'New message in your trip chat.',
            ),
          ),
        );
      }
      return;
    }

    if (tripId != null) retrieveTripRequestInfo(tripId.toString());
  }

  Future<void> retrieveTripRequestInfo(String tripID) async {
    final trip = await ApiService.getTripDetails(tripID);
    if (trip == null) {
      log('Trip $tripID could not be loaded from Django.');
      return;
    }
    if (trip['status'] != 'requested') return;
    if (!NotificationDialog.claimTripRequest(tripID)) return;

    try {
      final tripDetails = TripDetails.fromApi(trip);
      await audioPlayer.play(AssetSource('audio/alert-sound.mp3'));
      final currentContext = navigatorKey.currentContext;
      if (currentContext == null || !currentContext.mounted) return;
      final navigator = Navigator.of(currentContext);
      final accepted = await showDialog<bool>(
        context: currentContext,
        barrierDismissible: false,
        builder: (_) => NotificationDialog(
          tripDetailsInfo: tripDetails,
          fareAmount: (trip['fare_estimate_etb'] ?? 0).toString(),
          bidAmount: trip['bid_amount_etb']?.toString(),
        ),
      );
      if (accepted == true) {
        positionStreamHomePage?.pause();
        if (!navigator.mounted) return;
        await navigator.push(
          MaterialPageRoute(
            builder: (_) => NewTripPage(newTripDetailsInfo: tripDetails),
          ),
        );
        positionStreamHomePage?.resume();
      }
    } catch (error, stackTrace) {
      log('Error opening Django trip request: $error\n$stackTrace');
    } finally {
      NotificationDialog.releaseTripRequest(tripID);
    }
  }
}
