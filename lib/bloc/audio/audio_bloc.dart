import 'dart:convert';
import 'dart:io';
import 'dart:ui';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/base/api_end_points.dart';
import '../../core/base/base_http_service.dart';
import '../../models/audio.dart';

part 'audio_event.dart';
part 'audio_state.dart';

class AudioBloc extends Bloc<AudioEvent, AudioState> with BaseHttpService {
  AudioBloc() : super(const AudioState()) {
    on<UploadAudio>(_onUploadAudio);
    on<GetAudios>(_onGetAudios);
    on<DeleteAudio>(_onDeleteAudio);
    on<GetAudioDetails>(_onGetAudioDetails);
    on<ResetAudioState>(_onResetState);
  }

  void _onResetState(ResetAudioState event, Emitter<AudioState> emit) {
    emit(const AudioState());
  }

  Future<void> _onGetAudios(GetAudios event, Emitter<AudioState> emit) async {
    try {
      emit(
        state.copyWith(
          fetchStatus: AudioFetchStatus.loading,
          fetchErrorMessage: null,
        ),
      );

      // TODO: Update this endpoint when backend is ready
      final url = '${ApiEndPoints.livebaseUrl}/api/section/${event.folderId}';

      final response = await get(url: url);

      if (response == null) {
        throw Exception('Failed to connect to server');
      }

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final dynamic responseData = jsonDecode(response.body);
        List<dynamic> jsonData = [];

        // Handle the specific response structure provided by user
        // {"success":true,"message":"...","data":{"...","audioIds":[...]}}
        if (responseData is Map<String, dynamic>) {
          if (responseData.containsKey('data') &&
              responseData['data'] is Map<String, dynamic>) {
            final data = responseData['data'];
            if (data.containsKey('audioIds') && data['audioIds'] is List) {
              jsonData = data['audioIds'];
            }
          }
          // Fallback for other potential structures
          else if (responseData.containsKey('data') &&
              responseData['data'] is List) {
            jsonData = responseData['data'];
          } else if (responseData.containsKey('audios') &&
              responseData['audios'] is List) {
            jsonData = responseData['audios'];
          } else if (responseData.containsKey('recordings') &&
              responseData['recordings'] is List) {
            jsonData = responseData['recordings'];
          }
          // If it's a single object (Map), wrap in list
          else if (!responseData.containsKey('data') &&
              !responseData.containsKey('success')) {
            jsonData = [responseData];
          }
        }
        // Direct list
        else if (responseData is List) {
          jsonData = responseData;
        }

        final audios = jsonData.map((json) => Audio.fromJson(json)).toList();

        // Convert Audio objects to JSON maps to match the dynamic type
        final audioMaps = audios.map((audio) => audio.toJson()).toList();

        print('Successfully parsed ${audioMaps.length} audios');

        emit(
          state.copyWith(
            fetchStatus: AudioFetchStatus.loaded,
            audios: audioMaps,
          ),
        );
      } else {
        throw Exception('Failed to load audios: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching audios: $e');
      emit(
        state.copyWith(
          fetchStatus: AudioFetchStatus.error,
          fetchErrorMessage: e.toString(),
        ),
      );
    }
  }

  Future<void> _onDeleteAudio(
    DeleteAudio event,
    Emitter<AudioState> emit,
  ) async {
    try {
      // Don't emit loading state here to avoid full screen loader,
      // instead we can use a separate status or handle it in UI

      final url = '${ApiEndPoints.livebaseUrl}/api/audio/${event.audioId}';

      final response = await delete(url: url);

      if (response == null) {
        event.onError?.call('Failed to connect to server');
        return;
      }

      if (response.statusCode == 200 || response.statusCode == 204) {
        // Remove the deleted audio from the current list
        final currentAudios = List<dynamic>.from(state.audios);
        currentAudios.removeWhere((audio) => audio['_id'] == event.audioId);

        emit(state.copyWith(audios: currentAudios));

        event.onSuccess?.call();
      } else {
        event.onError?.call('Failed to delete audio: ${response.statusCode}');
      }
    } catch (e) {
      print('Error deleting audio: $e');
      event.onError?.call(e.toString());
    }
  }

  //To Get All Audios Present in a Folder

  Future<void> _onGetAudioDetails(
    GetAudioDetails event,
    Emitter<AudioState> emit,
  ) async {
    try {
      final url = '${ApiEndPoints.livebaseUrl}/api/audio/${event.audioId}';
      final response = await get(url: url);

      if (response == null) {
        event.onError?.call('Failed to connect to server');
        return;
      }

      if (response.statusCode == 200) {
        final dynamic responseData = jsonDecode(response.body);
        Map<String, dynamic> audioData = {};

        if (responseData is Map<String, dynamic>) {
          if (responseData.containsKey('data')) {
            audioData = responseData['data'];
          } else {
            audioData = responseData;
          }
        }
        if (audioData.isNotEmpty) {
          final audio = Audio.fromJson(audioData);
          event.onSuccess?.call(audio);
        } else {
          event.onError?.call('Invalid audio data');
        }
      } else {
        event.onError?.call('Failed to fetch details: ${response.statusCode}');
      }
    } catch (e) {
      print('Error fetching audio details: $e');
      event.onError?.call(e.toString());
    }
  }

  //To Upload Audio to a Folder

  Future<void> _onUploadAudio(
    UploadAudio event,
    Emitter<AudioState> emit,
  ) async {
    try {
      emit(
        state.copyWith(
          uploadStatus: AudioUploadStatus.uploading,
          uploadProgress: 0.0,
        ),
      );

      // Get auth token
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? token = prefs.getString('auth_token');

      if (token == null || token.isEmpty) {
        emit(
          state.copyWith(
            uploadStatus: AudioUploadStatus.failure,
            uploadErrorMessage: 'Authentication token not found',
          ),
        );
        event.onError?.call('Authentication token not found');
        return;
      }

      // Prepare the upload URL
      final url = ApiEndPoints.uploadAudio(event.folderId);
      print('Uploading audio to: $url');

      // Create multipart request
      var request = http.MultipartRequest('POST', Uri.parse(url));

      // Add headers
      request.headers['x-auth-token'] = token;
      request.headers['authorization'] = token;

      // Get the file
      File audioFile = File(event.audioFilePath);

      if (!await audioFile.exists()) {
        emit(
          state.copyWith(
            uploadStatus: AudioUploadStatus.failure,
            uploadErrorMessage: 'Audio file not found',
          ),
        );
        event.onError?.call('Audio file not found');
        return;
      }

      // Determine file name
      String fileName = event.fileName ?? audioFile.path.split('/').last;
      if (fileName.isEmpty) {
        fileName = audioFile.path.split('\\').last;
      }

      print('Uploading file: $fileName');

      request.fields['title'] = event.title;
      request.fields['type'] = event.type;
      request.fields['language'] = event.language;
      request.fields['priority'] = event.priority;
      // Add the audio file to form-data with key "audio"
      request.files.add(
        await http.MultipartFile.fromPath(
          'audio',
          audioFile.path,
          filename: fileName,
        ),
      );

      // Send the request
      var streamedResponse = await request.send();

      // Get the response
      var response = await http.Response.fromStream(streamedResponse);

      print('Upload response status: ${response.statusCode}');
      print('Upload response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        Map<String, dynamic> responseData = {};
        try {
          responseData = jsonDecode(response.body);
        } catch (e) {
          responseData = {'message': 'Upload successful'};
        }

        emit(
          state.copyWith(
            uploadStatus: AudioUploadStatus.success,
            uploadProgress: 1.0,
            uploadResponse: responseData,
          ),
        );

        event.onSuccess?.call(responseData);
        print('Audio uploaded successfully');
      } else {
        String errorMsg = 'Upload failed with status: ${response.statusCode}';
        try {
          var errorBody = jsonDecode(response.body);
          errorMsg = errorBody['message'] ?? errorMsg;
        } catch (e) {
          // Use default error message
        }

        emit(
          state.copyWith(
            uploadStatus: AudioUploadStatus.failure,
            uploadErrorMessage: errorMsg,
          ),
        );

        event.onError?.call(errorMsg);
        print('Upload error: $errorMsg');
      }
    } catch (e) {
      print('Exception uploading audio: $e');
      emit(
        state.copyWith(
          uploadStatus: AudioUploadStatus.failure,
          uploadErrorMessage: e.toString(),
        ),
      );
      event.onError?.call(e.toString());
    }
  }
}
