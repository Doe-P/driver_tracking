import 'dart:developer';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

class DutyScreen extends StatefulWidget {
  const DutyScreen({super.key});

  @override
  State<DutyScreen> createState() => _DutyScreenState();
}

class _DutyScreenState extends State<DutyScreen> {
  bool _onDuty = false;
  final driverId = "driver_123"; // replace with auth user ID

  final LocationSettings locationSettings = const LocationSettings(
    timeLimit: Duration(seconds: 10),
    accuracy: LocationAccuracy.high,
  );

  void _toggleDuty() async {
    setState(() {
      _onDuty = !_onDuty;
    });

    Geolocator.getPositionStream(locationSettings: locationSettings).listen((
      Position position,
    ) async {
      log(
        "New position: ${position.latitude}, ${position.longitude}, accuracy: ${position.accuracy}m",
      );
      if (_onDuty) {
        // End shift
        await FirebaseFirestore.instance
            .collection('drivers_location')
            .doc(driverId)
            .set({
              'lat': position.latitude,
              'lng': position.longitude,
              'speed': position.speed,
              'heading': position.heading,
              'timestamp': FieldValue.serverTimestamp(),
              'status': 'on_duty',
            }, SetOptions(merge: true));
      } else {
        // Start shift
        await FirebaseFirestore.instance
            .collection('drivers_location')
            .doc(driverId)
            .set({
              'lat': position.latitude,
              'lng': position.longitude,
              'speed': position.speed,
              'heading': position.heading,
              'timestamp': FieldValue.serverTimestamp(),
              'status': 'off_duty',
            }, SetOptions(merge: true));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Driver Shift")),
      body: Center(
        child: ElevatedButton(
          onPressed: _toggleDuty,
          style: ElevatedButton.styleFrom(
            backgroundColor: _onDuty ? Colors.red : Colors.green,
          ),
          child: Text(_onDuty ? "End Shift" : "Start Shift"),
        ),
      ),
    );
  }
}
