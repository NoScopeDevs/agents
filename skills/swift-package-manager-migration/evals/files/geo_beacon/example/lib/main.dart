import 'package:flutter/material.dart';
import 'package:geo_beacon/geo_beacon.dart';

void main() => runApp(const MaterialApp(home: BeaconPage()));

class BeaconPage extends StatelessWidget {
  const BeaconPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => GeoBeacon().scan('lobby'),
          child: const Text('Scan lobby'),
        ),
      ),
    );
  }
}
