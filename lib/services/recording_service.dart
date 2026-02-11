import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/recording.dart';

class RecordingService {
  static RecordingService? _instance;
  static RecordingService get instance => _instance ??= RecordingService._();

  RecordingService._();

  List<Recording> _recordings = [];
  List<Folder> _folders = [];
  String? _tempRecordingPath;

  List<Recording> get recordings => _recordings;
  List<Folder> get folders => _folders;
  String? get tempRecordingPath => _tempRecordingPath;

  void setTempRecordingPath(String? path) {
    _tempRecordingPath = path;
  }

  Future<String> get _recordingsDirectory async {
    final directory = await getApplicationDocumentsDirectory();
    final recordingsDir = Directory('${directory.path}/recordings');
    if (!await recordingsDir.exists()) {
      await recordingsDir.create(recursive: true);
    }
    return recordingsDir.path;
  }

  Future<String> get _metadataFilePath async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/recordings_metadata.json';
  }

  Future<String> get _foldersFilePath async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/folders_metadata.json';
  }

  // Initialize and load data from storage
  Future<void> initialize() async {
    await _loadFolders();
    await _loadRecordings();
  }

  // Recording Methods
  Future<void> _loadRecordings() async {
    try {
      final filePath = await _metadataFilePath;
      final file = File(filePath);

      if (await file.exists()) {
        final content = await file.readAsString();
        final List<dynamic> jsonList = json.decode(content);
        _recordings = jsonList.map((json) => Recording.fromJson(json)).toList();

        // Sort by creation date (newest first)
        _recordings.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      }
    } catch (e) {
      print('Error loading recordings: $e');
      _recordings = [];
    }
  }

  Future<void> _saveRecordings() async {
    try {
      final filePath = await _metadataFilePath;
      final file = File(filePath);
      final jsonList = _recordings.map((r) => r.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      print('Error saving recordings: $e');
    }
  }

  Future<String> generateRecordingPath() async {
    final dir = await _recordingsDirectory;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '$dir/recording_$timestamp.m4a';
  }

  Future<Recording> saveRecording({
    required String tempFilePath,
    required String title,
    required String folderName,
    required String folderId,
    required int durationInSeconds,
    required String type,
    required String language,
    required String priority,
  }) async {
    // Generate final file path
    final dir = await _recordingsDirectory;
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final finalPath = '$dir/recording_$timestamp.m4a';

    // Move temp file to final location
    final tempFile = File(tempFilePath);
    if (await tempFile.exists()) {
      await tempFile.rename(finalPath);
    }

    // Format duration
    final minutes = (durationInSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (durationInSeconds % 60).toString().padLeft(2, '0');
    final durationString = '$minutes:$seconds';

    // Create recording object
    final recording = Recording(
      id: timestamp.toString(),
      title: title.isNotEmpty ? title : 'New Recording',
      filePath: finalPath,
      folderName: folderName,
      folderId: folderId,
      duration: durationString,
      durationInSeconds: durationInSeconds,
      createdAt: DateTime.now(),
      type: type,
      language: language,
      priority: priority,
    );

    // Add to list and save
    _recordings.insert(0, recording);
    await _saveRecordings();

    // Update folder recording count
    await _updateFolderCount(folderId);

    // Clear temp path
    _tempRecordingPath = null;

    return recording;
  }

  Future<void> deleteRecording(String recordingId) async {
    final recordingIndex = _recordings.indexWhere((r) => r.id == recordingId);
    if (recordingIndex != -1) {
      final recording = _recordings[recordingIndex];

      // Soft delete - mark as deleted
      _recordings[recordingIndex] = recording.copyWith(
        deletedAt: DateTime.now(),
      );
      await _saveRecordings();

      // Update folder count
      await _updateFolderCount(recording.folderId);
    }
  }

  Future<void> restoreRecording(String recordingId) async {
    final recordingIndex = _recordings.indexWhere((r) => r.id == recordingId);
    if (recordingIndex != -1) {
      final recording = _recordings[recordingIndex];

      // Clear deletedAt timestamp
      _recordings[recordingIndex] = recording.copyWith(deletedAt: null);
      await _saveRecordings();

      // Update folder count
      await _updateFolderCount(recording.folderId);
    }
  }

  Future<void> permanentlyDeleteRecording(String recordingId) async {
    final recordingIndex = _recordings.indexWhere((r) => r.id == recordingId);
    if (recordingIndex != -1) {
      final recording = _recordings[recordingIndex];

      // Delete the audio file
      final file = File(recording.filePath);
      if (await file.exists()) {
        await file.delete();
      }

      // Remove from list
      _recordings.removeAt(recordingIndex);
      await _saveRecordings();

      // Update folder count if not deleted
      if (recording.deletedAt == null) {
        await _updateFolderCount(recording.folderId);
      }
    }
  }

  List<Recording> getTrashedRecordings() {
    return _recordings.where((r) => r.deletedAt != null).toList()
      ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));
  }

  Future<void> cleanupExpiredTrashItems() async {
    final now = DateTime.now();
    final expiredRecordings = _recordings.where((r) {
      if (r.deletedAt == null) return false;
      final difference = now.difference(r.deletedAt!);
      return difference.inDays >= 30;
    }).toList();

    for (final recording in expiredRecordings) {
      await permanentlyDeleteRecording(recording.id);
    }
  }

  Future<void> discardTempRecording() async {
    if (_tempRecordingPath != null) {
      final file = File(_tempRecordingPath!);
      if (await file.exists()) {
        await file.delete();
      }
      _tempRecordingPath = null;
    }
  }

  List<Recording> getRecordingsByFolder(String folderId) {
    return _recordings
        .where((r) => r.folderId == folderId && r.deletedAt == null)
        .toList();
  }

  List<Recording> getRecordingsByFolderName(String folderName) {
    return _recordings
        .where((r) => r.folderName == folderName && r.deletedAt == null)
        .toList();
  }

  Recording? getRecordingById(String id) {
    try {
      return _recordings.firstWhere((r) => r.id == id);
    } catch (e) {
      return null;
    }
  }

  // Folder Methods
  Future<void> _loadFolders() async {
    try {
      final filePath = await _foldersFilePath;
      final file = File(filePath);

      if (await file.exists()) {
        final content = await file.readAsString();
        final List<dynamic> jsonList = json.decode(content);
        _folders = jsonList.map((json) => Folder.fromJson(json)).toList();
      }
    } catch (e) {
      print('Error loading folders: $e');
      _folders = [];
    }
  }

  Future<void> _saveFolders() async {
    try {
      final filePath = await _foldersFilePath;
      final file = File(filePath);
      final jsonList = _folders.map((f) => f.toJson()).toList();
      await file.writeAsString(json.encode(jsonList));
    } catch (e) {
      print('Error saving folders: $e');
    }
  }

  Future<Folder> createFolder(String name) async {
    final folder = Folder(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
    );
    _folders.add(folder);
    await _saveFolders();
    return folder;
  }

  Future<void> deleteFolder(String folderId) async {
    // Delete all recordings in the folder
    final folderRecordings = getRecordingsByFolder(folderId);
    for (final recording in folderRecordings) {
      await deleteRecording(recording.id);
    }

    // Remove folder
    _folders.removeWhere((f) => f.id == folderId);
    await _saveFolders();
  }

  Future<void> _updateFolderCount(String folderId) async {
    final count = _recordings
        .where((r) => r.folderId == folderId && r.deletedAt == null)
        .length;
    final folderIndex = _folders.indexWhere((f) => f.id == folderId);

    if (folderIndex != -1) {
      _folders[folderIndex] = _folders[folderIndex].copyWith(
        recordingCount: count,
      );
      await _saveFolders();
    }
  }

  Folder? getFolderById(String id) {
    try {
      return _folders.firstWhere((f) => f.id == id);
    } catch (e) {
      return null;
    }
  }

  int getFolderRecordingCount(String folderId) {
    return _recordings
        .where((r) => r.folderId == folderId && r.deletedAt == null)
        .length;
  }
}
