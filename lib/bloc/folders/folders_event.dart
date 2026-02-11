part of 'folders_bloc.dart';

abstract class FoldersEvent extends Equatable {
  const FoldersEvent();

  @override
  List<Object?> get props => [];
}

class CreateFolder extends FoldersEvent {
  final String title;
  final String type;
  final String? workspaceId;
  final Function(Map<String, dynamic> folder)? onSuccess;
  final Function(String error)? onError;

  const CreateFolder({
    required this.title,
    required this.type,
    this.workspaceId,
    this.onSuccess,
    this.onError,
  });

  @override
  List<Object?> get props => [title, type, workspaceId];
}

class GetFolders extends FoldersEvent {
  final Function(List<Map<String, dynamic>> folders)? onSuccess;
  final Function(String error)? onError;

  const GetFolders({
    this.onSuccess,
    this.onError,
  });

  @override
  List<Object?> get props => [];
}

class UpdateFolder extends FoldersEvent {
  final String folderId;
  final String? title;
  final String? type;
  final Function(Map<String, dynamic> folder)? onSuccess;
  final Function(String error)? onError;

  const UpdateFolder({
    required this.folderId,
    this.title,
    this.type,
    this.onSuccess,
    this.onError,
  });

  @override
  List<Object?> get props => [folderId, title, type];
}

class DeleteFolder extends FoldersEvent {
  final String folderId;
  final Function()? onSuccess;
  final Function(String error)? onError;

  const DeleteFolder({
    required this.folderId,
    this.onSuccess,
    this.onError,
  });

  @override
  List<Object?> get props => [folderId];
}
