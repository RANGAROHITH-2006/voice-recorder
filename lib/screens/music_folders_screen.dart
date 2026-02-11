import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../bloc/audio/audio_bloc.dart';
import '../widgets/app_popups.dart';
import '../widgets/common_container.dart';

class MusicFolderScreen extends StatefulWidget {
  final String folderId;
  final String folderName;

  const MusicFolderScreen({
    super.key,
    required this.folderId,
    required this.folderName,
  });

  @override
  State<MusicFolderScreen> createState() => _MusicFolderScreenState();
}

class _MusicFolderScreenState extends State<MusicFolderScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'All';
  bool _showFilterDropdown = false;
  final List<String> _filterOptions = ['All', 'Client', 'Company', 'Personal'];

  @override
  void initState() {
    super.initState();
    // Fetch audios when screen loads
    context.read<AudioBloc>().add(GetAudios(folderId: widget.folderId));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _deleteAudio(String audioId) async {
    final confirmed = await AppPopups.showDeleteRecordingDialog(
      context: context,
      title: 'Audio',
    );

    if (confirmed == true && mounted) {
      context.read<AudioBloc>().add(
            DeleteAudio(
              audioId: audioId,
              onSuccess: () {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Audio deleted successfully'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },onError: (error) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error deleting audio: $error'),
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
          onPressed: () => context.pop(),
          icon: const Icon(Icons.arrow_back, color: Colors.white),
        ),
        title: BlocBuilder<AudioBloc, AudioState>(
          builder: (context, state) {
            final audios = state.audios;
            final filteredCount = audios.length;

            return Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (_selectedFilter != 'All') ...[
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFB2C36),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                _selectedFilter,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            const Text(
                              '-',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Flexible(
                            child: Text(
                              widget.folderName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '$filteredCount recordings',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        centerTitle: false,
        actions: [
          Stack(
            children: [
              IconButton(
                onPressed: () {
                  setState(() {
                    _showFilterDropdown = !_showFilterDropdown;
                  });
                },
                icon: SvgPicture.asset(
                  'assets/svgs/filter.svg',
                  width: 18,
                  height: 18,
                  colorFilter: const ColorFilter.mode(
                    Colors.white,
                    BlendMode.srcIn,
                  ),
                ),
              ),
              if (_showFilterDropdown)
                Positioned(
                  top: 48,
                  right: 0,
                  child: _buildFilterDropdown(),
                ),
            ],
          ),
        ],
      ),
      body: Stack(
        children: [
          SafeArea(
            child: BlocBuilder<AudioBloc, AudioState>(
              builder: (context, state) {
                if (state.fetchStatus == AudioFetchStatus.loading) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFFFB2C36),
                    ),
                  );
                }

                if (state.fetchStatus == AudioFetchStatus.error) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Color(0xFFFB2C36),
                          size: 60,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Error loading audios',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          state.fetchErrorMessage ?? 'Unknown error',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: () {
                            context.read<AudioBloc>().add(
                                  GetAudios(folderId: widget.folderId),
                                );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFB2C36),
                          ),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                if (state.audios.isEmpty) {
                  return _buildEmptyState();
                }

                return _buildRecordingsList(state.audios);
              },
            ),
          ),
          if (_showFilterDropdown)
            GestureDetector(
              onTap: () {
                setState(() {
                  _showFilterDropdown = false;
                });
              },
              child: Container(
                color: Colors.transparent,
              ),
            ),
        ],
      ),
    );
  }

  void _selectFilter(String filter) {
    setState(() {
      _selectedFilter = filter;
      _showFilterDropdown = false;
    });
    // Refresh audios when filter changes
    // Note: Actual filtering can be implemented in the UI or backend
    context.read<AudioBloc>().add(GetAudios(folderId: widget.folderId));
  }

  Widget _buildFilterDropdown() {
    return Container(
      width: 200,
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A1A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF2A2A2A)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                border: Border(
                  bottom: BorderSide(color: Color(0xFF2A2A2A)),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'All',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _showFilterDropdown = false;
                      });
                    },
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xFFFB2C36),
                      ),
                      child: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Filter options
            ..._filterOptions.map((filter) {
              final isSelected = _selectedFilter == filter;
              IconData icon;
              switch (filter) {
                case 'Client':
                  icon = Icons.business_center;
                  break;
                case 'Company':
                  icon = Icons.business;
                  break;
                case 'Personal':
                  icon = Icons.person;
                  break;
                default:
                  icon = Icons.select_all;
              }

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _selectFilter(filter),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFFFB2C36).withOpacity(0.1)
                          : Colors.transparent,
                      border: const Border(
                        bottom: BorderSide(color: Color(0xFF2A2A2A)),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          icon,
                          color: isSelected
                              ? const Color(0xFFFB2C36)
                              : Colors.grey,
                          size: 18,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          filter,
                          style: TextStyle(
                            color: isSelected ? Colors.white : Colors.grey,
                            fontSize: 14,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w400,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: const Color(0xFF1A1A1A),
              borderRadius: BorderRadius.circular(60),
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/svgs/audio.svg',
                width: 50,
                height: 50,
                colorFilter: const ColorFilter.mode(
                  Colors.grey,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No Recordings Yet',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Start recording to add to this folder',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingsList(List<dynamic> audios) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: audios.length,
      itemBuilder: (context, index) {
        final audio = audios[index];
        return _buildRecordingItem(audio);
      },
    );
  }

  Widget _buildRecordingItem(Map<String, dynamic> audio) {
    final String audioId = audio['_id'] ?? '';
    final String title = audio['title'] ?? 'Untitled';
    final String language = audio['language'] ?? 'Unknown';
    final bool isTranscriptGenerated = audio['isTranscriptGenerated'] ?? false;
    final bool isTranslated = audio['isTranslated'] ?? false;
    final String priority = audio['priority'] ?? "";
    
    // Format timestamp
    String dateString = 'Unknown date';
    try {
      if (audio['timestamp'] != null) {
        final DateTime timestamp = DateTime.parse(audio['timestamp']);
        dateString = '${timestamp.day}/${timestamp.month}/${timestamp.year} ${timestamp.hour}:${timestamp.minute.toString().padLeft(2, '0')}';
      }
    } catch (e) {
      print('Error parsing timestamp: $e');
    }

    return GestureDetector(
      onTap: () {
        context.push('/recording-details', extra: {'audioId': audioId, 'audio': null});
        // Note: You might need to update your router config to accept these parameters
        // or pass audio object as initial data:
        // context.push('/recording-details/$audioId', extra: Audio.fromJson(audio));
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0D0D0D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF1A1A1A), width: 1),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Play button
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFFB2C36), Color(0xFFC10007)],
                  ),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),

              // Recording info
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Title and delete button
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => _deleteAudio(audioId),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                          icon: SvgPicture.asset(
                            'assets/svgs/delete.svg',
                            width: 18,
                            height: 18,
                            colorFilter: const ColorFilter.mode(
                              Colors.white,
                              BlendMode.srcIn,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),

                    // Date and time
                    Text(
                      dateString,
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                    const SizedBox(height: 8),

                    // Badges row
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        CommonWidgets.buildGlassBadge(
                          priority == 'high' ? 'High' : priority == 'medium' ? 'Medium' : 'Low',
                          priority == 'high'
                              ? const Color(0xFFE53935)
                              : priority == 'medium'
                                  ? const Color(0xFFFF9800)
                                  : const Color(0xFF4CAF50),
                        ),
                        CommonWidgets.buildTextBadge(language),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Status row
                    Row(
                      children: [
                        CommonWidgets.buildStatusItem(
                          isTranscriptGenerated ? Icons.check_circle : Icons.cancel,
                          'Transcript',
                          isTranscriptGenerated ? const Color(0xFF4CAF50) : Colors.grey,
                        ),
                        const SizedBox(width: 12),
                        CommonWidgets.buildStatusItem(
                          isTranslated ? Icons.check_circle : Icons.cancel,
                          'Translated',
                          isTranslated ? const Color(0xFF2196F3) : Colors.grey,
                        ),
                        const SizedBox(width: 12),
                        CommonWidgets.buildCostBadge('\$0.00'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
