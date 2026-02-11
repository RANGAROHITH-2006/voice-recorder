part of 'audio_bloc.dart';

enum AudioUploadStatus {
  initial,
  uploading,
  success,
  failure,
}

enum AudioFetchStatus {
  initial,
  loading,
  loaded,
  error,
}

class AudioState extends Equatable {
  // Upload related
  final AudioUploadStatus uploadStatus;
  final double uploadProgress;
  final String? uploadErrorMessage;
  final Map<String, dynamic>? uploadResponse;

  // Fetch related
  final AudioFetchStatus fetchStatus;
  final List<dynamic> audios; // Using dynamic to match your API response
  final String? fetchErrorMessage;

  const AudioState({
    this.uploadStatus = AudioUploadStatus.initial,
    this.uploadProgress = 0.0,
    this.uploadErrorMessage,
    this.uploadResponse,
    this.fetchStatus = AudioFetchStatus.initial,
    this.audios = const [],
    this.fetchErrorMessage,
  });

  AudioState copyWith({
    AudioUploadStatus? uploadStatus,
    double? uploadProgress,
    String? uploadErrorMessage,
    Map<String, dynamic>? uploadResponse,
    AudioFetchStatus? fetchStatus,
    List<dynamic>? audios,
    String? fetchErrorMessage,
  }) {
    return AudioState(
      uploadStatus: uploadStatus ?? this.uploadStatus,
      uploadProgress: uploadProgress ?? this.uploadProgress,
      uploadErrorMessage: uploadErrorMessage ?? this.uploadErrorMessage,
      uploadResponse: uploadResponse ?? this.uploadResponse,
      fetchStatus: fetchStatus ?? this.fetchStatus,
      audios: audios ?? this.audios,
      fetchErrorMessage: fetchErrorMessage ?? this.fetchErrorMessage,
    );
  }

  @override
  List<Object?> get props => [
        uploadStatus,
        uploadProgress,
        uploadErrorMessage,
        uploadResponse,
        fetchStatus,
        audios,
        fetchErrorMessage,
      ];
}
