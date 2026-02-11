part of 'folders_bloc.dart';

enum FoldersStatus {
  initial,
  loading,
  success,
  failure,
}

class FoldersState extends Equatable {
  final FoldersStatus status;
  final List<Map<String, dynamic>> folders;
  final String? errorMessage;

  const FoldersState({
    this.status = FoldersStatus.initial,
    this.folders = const [],
    this.errorMessage,
  });

  FoldersState copyWith({
    FoldersStatus? status,
    List<Map<String, dynamic>>? folders,
    String? errorMessage,
  }) {
    return FoldersState(
      status: status ?? this.status,
      folders: folders ?? this.folders,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [status, folders, errorMessage];
}
