part of 'audio_bloc.dart';

// Since AudioBloc part files share imports, we don't need to import Audio here 
// if it's imported in the main file. However, for clarity:
// import '../../models/audio.dart';

abstract class AudioEvent extends Equatable {
  const AudioEvent();

  @override
  List<Object?> get props => [];
}

class UploadAudio extends AudioEvent {
  final String folderId;
  final String priority;
  final String language;
  final String title;
  final String type;
  final String audioFilePath;
  final String? fileName;
  final Function(Map<String, dynamic> response)? onSuccess;
  final Function(String error)? onError;
  final Function(double progress)? onProgress;

  const UploadAudio({
    required this.folderId,
    required this.audioFilePath,
    required this.priority,
    required this.language,
    required this.title,
    required this.type,
    this.fileName,
    this.onSuccess,
    this.onError,
    this.onProgress,
  });

  @override
  List<Object?> get props => [folderId, audioFilePath, priority, language, title, type, fileName];
}

class GetAudios extends AudioEvent {
  final String folderId;

  const GetAudios({required this.folderId});

  @override
  List<Object?> get props => [folderId];
}

class DeleteAudio extends AudioEvent {
  final String audioId;
  final VoidCallback? onSuccess;
  final Function(String error)? onError;

  const DeleteAudio({
    required this.audioId,
    this.onSuccess,
    this.onError,
  });

  @override
  List<Object?> get props => [audioId];
}

class GetAudioDetails extends AudioEvent {
  final String audioId;
  final Function(Audio audio)? onSuccess;
  final Function(String error)? onError;

  const GetAudioDetails({
    required this.audioId,
    this.onSuccess,
    this.onError,
  });

  @override
  List<Object?> get props => [audioId];
}

class ResetAudioState extends AudioEvent {}
