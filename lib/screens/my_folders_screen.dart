import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:voice_recorder/bloc/folders/folders_bloc.dart';
import '../widgets/app_popups.dart';

class MyFoldersScreen extends StatefulWidget {
  const MyFoldersScreen({super.key});

  @override
  State<MyFoldersScreen> createState() => _MyFoldersScreenState();
}

class _MyFoldersScreenState extends State<MyFoldersScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _filteredFolders = [];

  @override
  void initState() {
    super.initState();
    print('MyFoldersScreen initialized');
    // Fetch folders from API when screen loads
    _loadFolders();
  }

  void _loadFolders() {
    context.read<FoldersBloc>().add(const GetFolders());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _filterFolders(String query, List<Map<String, dynamic>> allFolders) {
    setState(() {
      if (query.isEmpty) {
        _filteredFolders = allFolders;
      } else {
        _filteredFolders = allFolders
            .where(
              (folder) =>
                  (folder['title']?.toString() ?? folder['name']?.toString() ?? '')
                      .toLowerCase()
                      .contains(query.toLowerCase()),
            )
            .toList();
      }
    });
  }

  void _deleteFolder(String folderId, String folderName) async {
    final confirmed = await AppPopups.showDeleteFolderDialog(
      context: context,
      folderName: folderName,
    );

    if (confirmed == true && mounted) {
      context.read<FoldersBloc>().add(
            DeleteFolder(
              folderId: folderId,
              onSuccess: () {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Folder deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _loadFolders();
                }
              },
              onError: (error) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error deleting folder: $error'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
            ),
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF000000),
      appBar: AppBar(
        backgroundColor: const Color(0xFF000000),
        elevation: 0,
        leading: IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
        title: const Text(
          'My Folders',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: BlocConsumer<FoldersBloc, FoldersState>(
        listener: (context, state) {
          if (state.status == FoldersStatus.failure && state.errorMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Colors.red,
              ),
            );
          }
        },
        builder: (context, state) {
          // Update filtered folders when state changes
          if (_searchController.text.isEmpty) {
            _filteredFolders = state.folders;
          } else {
            _filterFolders(_searchController.text, state.folders);
          }

          return SafeArea(
            child: Column(
              children: [
                // Search bar
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1A1A),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (query) => _filterFolders(query, state.folders),
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: 'Search folders...',
                        hintStyle: TextStyle(color: Colors.grey[600]),
                        prefixIcon: Icon(Icons.search, color: Colors.grey[600]),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                // Folders list or empty/loading state
                Expanded(
                  child: _buildContent(state),
                ),
                // Start Recording button
                Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: _buildStartRecordingButton(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildContent(FoldersState state) {
    if (state.status == FoldersStatus.loading) {
      return _buildLoadingState();
    } else if (state.status == FoldersStatus.failure) {
      return _buildErrorState(state.errorMessage ?? 'An error occurred');
    } else if (state.folders.isEmpty) {
      return _buildEmptyState();
    } else if (_filteredFolders.isEmpty && _searchController.text.isNotEmpty) {
      return _buildNoResultsState();
    } else {
      return _buildFoldersList();
    }
  }

  Widget _buildLoadingState() {
    return const Center(
      child: CircularProgressIndicator(
        color: Color(0xFFFB2C36),
      ),
    );
  }

  Widget _buildErrorState(String errorMessage) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 60,
          ),
          const SizedBox(height: 16),
          Text(
            'Error loading folders',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              errorMessage,
              style: TextStyle(color: Color(0xFF6A7282), fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _loadFolders,
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFB2C36),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Text(
                'Retry',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(60),
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/svgs/folder.svg',
                width: 40,
                height: 40,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No Folders Yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start recording and save to create your first folder',
            style: TextStyle(color: Color(0xFF6A7282), fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.search_off,
            color: Colors.grey[600],
            size: 60,
          ),
          const SizedBox(height: 16),
          const Text(
            'No Results Found',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Try searching with different keywords',
            style: TextStyle(color: Color(0xFF6A7282), fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildFoldersList() {
    return RefreshIndicator(
      onRefresh: () async {
        _loadFolders();
        // Wait a bit for the API call to complete
        await Future.delayed(const Duration(milliseconds: 500));
      },
      color: const Color(0xFFFB2C36),
      backgroundColor: const Color(0xFF1A1A1A),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _filteredFolders.length,
        itemBuilder: (context, index) {
          final folder = _filteredFolders[index];
          return _buildFolderItem(folder);
        },
      ),
    );
  }

  Widget _buildFolderItem(Map<String, dynamic> folder) {
    final folderId = folder['_id']?.toString() ?? folder['id']?.toString() ?? '';
    final folderName = folder['title']?.toString() ?? folder['name']?.toString() ?? 'Unnamed Folder';
    // Get recording count from audioIds array length
    final audioIds = folder['audioIds'];
    final recordingCount = audioIds is List ? audioIds.length : (folder['recordingCount'] ?? folder['recording_count'] ?? 0);
    const color = Color(0xFF99A1AF);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Center(
            child: SvgPicture.asset(
              'assets/svgs/folder.svg',
              width: 24,
              height: 24,
              colorFilter: const ColorFilter.mode(color, BlendMode.srcIn),
            ),
          ),
        ),
        title: Text(
          folderName,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          '$recordingCount total recording${recordingCount > 1 || recordingCount == 0 ? 's' : ''}',
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: () => _deleteFolder(folderId, folderName),
              icon: SvgPicture.asset(
                'assets/svgs/delete.svg',
                width: 20,
                height: 20,
                colorFilter: const ColorFilter.mode(
                  Colors.grey,
                  BlendMode.srcIn,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey),
          ],
        ),
        onTap: () {
          // Navigate to folder details
          context.push(
            '/folders/$folderId?name=${Uri.encodeComponent(folderName)}',
          );
        },
      ),
    );
  }

  Widget _buildStartRecordingButton() {
    return GestureDetector(
      onTap: () {
        context.pop();
      },
      child: Container(
        width: 260,
        height: 56,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFFB2C36), Color(0xFFC10007)],
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
          ),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/svgs/audio.svg',
              width: 20,
              height: 20,
              colorFilter: const ColorFilter.mode(
                Colors.white,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Start Recording',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}