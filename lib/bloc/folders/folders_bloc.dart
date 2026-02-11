import 'dart:convert';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/base/api_end_points.dart';
import '../../core/base/base_http_service.dart';

part 'folders_event.dart';
part 'folders_state.dart';

class FoldersBloc extends Bloc<FoldersEvent, FoldersState>
    with BaseHttpService {
  FoldersBloc() : super(const FoldersState()) {
    on<CreateFolder>(_onCreateFolder);
    on<GetFolders>(_onGetFolders);
    on<UpdateFolder>(_onUpdateFolder);
    on<DeleteFolder>(_onDeleteFolder);
  }

  /// Create a new folder/section via API
  Future<Map<String, dynamic>?> _createFolderApi({
    required String title,
    required String type,
    String? workspaceId,
  }) async {
    try {
      final url = await ApiEndPoints.createSection;

      final body = {'title': title, 'type': type, 'workspace_id': 'ID'};

      print('Creating folder: $body');

      final response = await post(url: url, body: body);

      if (response != null) {
        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = jsonDecode(response.body);
          print('Folder created successfully: $data');
          return data;
        } else {
          print('Error creating folder: ${response.statusCode}');
          print('Response: ${response.body}');
          return null;
        }
      }
      return null;
    } catch (e) {
      print('Exception creating folder: $e');
      return null;
    }
  }

  /// Get all folders/sections from API
  Future<List<Map<String, dynamic>>?> _getFoldersApi() async {
    try {
      print('Fetching folders from API...');
      final url = await ApiEndPoints.getSections;

      final response = await get(url: url);

      if (response != null) {
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          print('Folders fetched successfully: $data');

          // Handle different response structures
          if (data is List) {
            return List<Map<String, dynamic>>.from(data);
          } else if (data is Map) {
            // Check for 'data' field first (current API structure)
            if (data.containsKey('data') && data['data'] is List) {
              print(
                'Parsing folders from data field, count: ${data['data'].length}',
              );
              return List<Map<String, dynamic>>.from(data['data']);
            }
            // Fallback to 'sections' field
            else if (data.containsKey('sections') && data['sections'] is List) {
              print('Parsing folders from sections field');
              return List<Map<String, dynamic>>.from(data['sections']);
            }
          }

          print('No folders found in response');
          return [];
        } else {
          print('Error fetching folders: ${response.statusCode}');
          print('Response: ${response.body}');
          return null;
        }
      }
      return null;
    } catch (e) {
      print('Exception fetching folders: $e');
      return null;
    }
  }

  /// Update a folder via API
  Future<Map<String, dynamic>?> _updateFolderApi({
    required String folderId,
    String? title,
    String? type,
  }) async {
    try {
      final url = '${await ApiEndPoints.createSection}/$folderId';

      final body = <String, dynamic>{};
      if (title != null) body['title'] = title;
      if (type != null) body['type'] = type;

      final response = await put(url: url, body: body);

      if (response != null) {
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          print('Folder updated successfully');
          return data;
        } else {
          print('Error updating folder: ${response.statusCode}');
          return null;
        }
      }
      return null;
    } catch (e) {
      print('Exception updating folder: $e');
      return null;
    }
  }

  /// Delete a folder via API
  Future<bool> _deleteFolderApi(String folderId) async {
    try {
      final url = '${await ApiEndPoints.createSection}/$folderId';

      final response = await delete(url: url);

      if (response != null) {
        if (response.statusCode == 200 || response.statusCode == 204) {
          print('Folder deleted successfully');
          return true;
        } else {
          print('Error deleting folder: ${response.statusCode}');
          return false;
        }
      }
      return false;
    } catch (e) {
      print('Exception deleting folder: $e');
      return false;
    }
  }

  Future<void> _onCreateFolder(
    CreateFolder event,
    Emitter<FoldersState> emit,
  ) async {
    try {
      emit(state.copyWith(status: FoldersStatus.loading));

      final result = await _createFolderApi(
        title: event.title,
        type: event.type,
        workspaceId: event.workspaceId,
      );

      if (result != null) {
        // After creating, fetch updated list
        final folders = await _getFoldersApi();

        emit(
          state.copyWith(
            status: FoldersStatus.success,
            folders: folders ?? state.folders,
          ),
        );

        event.onSuccess?.call(result);
      } else {
        emit(
          state.copyWith(
            status: FoldersStatus.failure,
            errorMessage: 'Failed to create folder',
          ),
        );
        event.onError?.call('Failed to create folder');
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: FoldersStatus.failure,
          errorMessage: e.toString(),
        ),
      );
      event.onError?.call(e.toString());
    }
  }

  Future<void> _onGetFolders(
    GetFolders event,
    Emitter<FoldersState> emit,
  ) async {
    try {
      emit(state.copyWith(status: FoldersStatus.loading));

      final folders = await _getFoldersApi();

      if (folders != null) {
        emit(state.copyWith(status: FoldersStatus.success, folders: folders));
        event.onSuccess?.call(folders);
      } else {
        emit(
          state.copyWith(
            status: FoldersStatus.failure,
            errorMessage: 'Failed to fetch folders',
          ),
        );
        event.onError?.call('Failed to fetch folders');
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: FoldersStatus.failure,
          errorMessage: e.toString(),
        ),
      );
      event.onError?.call(e.toString());
    }
  }

  Future<void> _onUpdateFolder(
    UpdateFolder event,
    Emitter<FoldersState> emit,
  ) async {
    try {
      emit(state.copyWith(status: FoldersStatus.loading));

      final result = await _updateFolderApi(
        folderId: event.folderId,
        title: event.title,
        type: event.type,
      );

      if (result != null) {
        // After updating, fetch updated list
        final folders = await _getFoldersApi();

        emit(
          state.copyWith(
            status: FoldersStatus.success,
            folders: folders ?? state.folders,
          ),
        );

        event.onSuccess?.call(result);
      } else {
        emit(
          state.copyWith(
            status: FoldersStatus.failure,
            errorMessage: 'Failed to update folder',
          ),
        );
        event.onError?.call('Failed to update folder');
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: FoldersStatus.failure,
          errorMessage: e.toString(),
        ),
      );
      event.onError?.call(e.toString());
    }
  }

  Future<void> _onDeleteFolder(
    DeleteFolder event,
    Emitter<FoldersState> emit,
  ) async {
    try {
      emit(state.copyWith(status: FoldersStatus.loading));
      final success = await _deleteFolderApi(event.folderId);

      if (success) {
        // After deleting, fetch updated list
        final folders = await _getFoldersApi();

        emit(
          state.copyWith(
            status: FoldersStatus.success,
            folders: folders ?? state.folders,
          ),
        );

        event.onSuccess?.call();
      } else {
        emit(
          state.copyWith(
            status: FoldersStatus.failure,
            errorMessage: 'Failed to delete folder',
          ),
        );
        event.onError?.call('Failed to delete folder');
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: FoldersStatus.failure,
          errorMessage: e.toString(),
        ),
      );
      event.onError?.call(e.toString());
    }
  }
}
