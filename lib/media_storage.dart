import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'media_storage_stub.dart'
    if (dart.library.io) 'media_storage_io.dart'
    if (dart.library.html) 'media_storage_web.dart' as platform;

Future<String> storeJournalMedia(XFile file) => platform.storeJournalMedia(file);
ImageProvider<Object> journalImageProvider(String path) => platform.journalImageProvider(path);
VideoPlayerController journalVideoController(String path) => platform.journalVideoController(path);
Future<void> deleteJournalMedia(String path) => platform.deleteJournalMedia(path);
