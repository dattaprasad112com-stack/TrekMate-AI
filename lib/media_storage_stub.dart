import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

Future<String> storeJournalMedia(XFile file) async =>
    'data:${file.mimeType ?? 'application/octet-stream'};base64,${base64Encode(await file.readAsBytes())}';

ImageProvider<Object> journalImageProvider(String path) =>
    MemoryImage(base64Decode(path.split(',').last));

VideoPlayerController journalVideoController(String path) =>
    VideoPlayerController.networkUrl(Uri.parse(path));

Future<void> deleteJournalMedia(String path) async {}
