import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:trailmate/l10n/l10n.dart';

class RecordHikePage extends StatefulWidget {
  const RecordHikePage({super.key});

  @override
  State<RecordHikePage> createState() => _RecordHikePageState();
}

class _RecordHikePageState extends State<RecordHikePage> {
  Position? _position;

  Future<void> _start() async {
    final permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) return;
    final position = await Geolocator.getCurrentPosition();
    setState(() => _position = position);
  }

  Future<void> _addPhoto() async {
    await ImagePicker().pickImage(source: ImageSource.camera);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.recordHikeTitle)),
      body: Center(
        child: Text(
          _position == null
              ? l10n.recordHikeIdle
              : l10n.recordHikeAt(_position!.latitude, _position!.longitude),
        ),
      ),
      persistentFooterButtons: [
        TextButton(onPressed: _addPhoto, child: Text(l10n.addPhotoButton)),
        FilledButton(onPressed: _start, child: Text(l10n.startHikeButton)),
      ],
    );
  }
}
