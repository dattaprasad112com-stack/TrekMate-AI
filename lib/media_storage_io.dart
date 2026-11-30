import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:video_player/video_player.dart';

Future<String> storeJournalMedia(XFile file) async {
  final directory = await getApplicationDocumentsDirectory();
  final mediaDirectory = Directory('${directory.path}/trekmate_journal_media');
  if (!await mediaDirectory.exists()) {
    await mediaDirectory.create(recursive: true);
  }
  final originalName = file.name.isEmpty ? 'media' : file.name;
  final safeName = originalName.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
  final dot = safeName.lastIndexOf('.');
  final baseName = dot > 0 ? safeName.substring(0, dot) : safeName;
  final extension = dot > 0 ? safeName.substring(dot) : '';
  final destination = File('${mediaDirectory.path}/${baseName}_${DateTime.now().microsecondsSinceEpoch}$extension');
  await File(file.path).copy(destination.path);
  return destination.path;
}

ImageProvider<Object> journalImageProvider(String path) => FileImage(File(path));

VideoPlayerController journalVideoController(String path) =>
    VideoPlayerController.file(File(path));

Future<void> deleteJournalMedia(String path) async {
  final file = File(path);
  if (await file.exists()) await file.delete();
}
