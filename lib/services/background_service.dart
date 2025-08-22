import 'dart:async';
import 'dart:developer';
import 'dart:ui';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:geolocator/geolocator.dart';

/// Entry point for background service
@pragma('vm:entry-point')
void onStart(ServiceInstance service) async {
  // Ensure plugins are registered
  DartPluginRegistrant.ensureInitialized();

  // ⚡ Initialize Firebase for this isolate
  await Firebase.initializeApp();

  // Android notification for foreground service
  if (service is AndroidServiceInstance) {
    service.setAsForegroundService();
    service.setForegroundNotificationInfo(
      title: "Driver Tracking",
      content: "Location service is running...",
    );
  }

  // ✅ Now start location stream after notification is set
  Geolocator.getPositionStream(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.bestForNavigation,
      distanceFilter: 10,
    ),
  ).listen((Position position) async {
    log("New position: ${position.latitude}, ${position.longitude}");
    // Send to Firestore / API
    await FirebaseFirestore.instance
        .collection('drivers_location')
        .doc('driver_location') // always the same doc
        .set({
          'lat': position.latitude,
          'lng': position.longitude,
          'speed': position.speed,
          'heading': position.heading,
          'timestamp': FieldValue.serverTimestamp(),
        });
  });
}

/// Initialize background service
Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    iosConfiguration: IosConfiguration(
      autoStart: true,
      onForeground: onStart,
      onBackground: onIosBackground,
    ),
    androidConfiguration: AndroidConfiguration(
      onStart: onStart,
      isForegroundMode: true,
      autoStart: true,
      notificationChannelId: 'driver_tracking_channel',
      initialNotificationTitle: 'Driver Tracking',
      initialNotificationContent: 'Background location is active',
      foregroundServiceTypes: [
        AndroidForegroundType.location,
        AndroidForegroundType.dataSync,
      ],
    ),
  );
  await service.startService();
}

/// Required for iOS background fetch
@pragma('vm:entry-point')
Future<bool> onIosBackground(ServiceInstance service) async {
  return true;
}
