import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:go_router/go_router.dart';
import '../models/recording.dart';
import '../services/recording_service.dart';
import '../widgets/app_popups.dart';
import '../widgets/common_container.dart';

class TrashScreen extends StatefulWidget {
  const TrashScreen({super.key});

  @override
  State<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends State<TrashScreen> {
  List<Recording> _trashedRecordings = [];

  @override
  void initState() {
    super.initState();
    _loadTrashedRecordings();
  }

  void _loadTrashedRecordings() {
    setState(() {
      _trashedRecordings = RecordingService.instance.getTrashedRecordings();
    });
  }

  Future<void> _restoreRecording(Recording recording) async {
    await RecordingService.instance.restoreRecording(recording.id);
    _loadTrashedRecordings();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Recording restored successfully'),
          backgroundColor: Color(0xFF4CAF50),
        ),
      );
    }
  }

  Future<void> _permanentlyDeleteRecording(Recording recording) async {
    final confirmed = await AppPopups.showDeleteRecordingDialog(
      context: context,
      title: recording.title,
    );

    if (confirmed == true && mounted) {
      await RecordingService.instance.permanentlyDeleteRecording(recording.id);
      _loadTrashedRecordings();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Recording permanently deleted'),
            backgroundColor: Color(0xFFE53935),
          ),
        );
      }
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
        title: const Text(
          'Trash',
          style: TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Warning banner
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF2A1A00),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFDC700), width: 1),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: Color(0xFFFDC700),
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Auto-delete in 30 days',
                          style: TextStyle(
                            color: Color(0xFFFDC700),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Items in trash will be permanently deleted after 30 days',
                          style: TextStyle(
                            color: Color(0xFFFDC700).withOpacity(0.8),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Recordings list or empty state
            Expanded(
              child: _trashedRecordings.isEmpty
                  ? _buildEmptyState()
                  : _buildRecordingsList(),
            ),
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
                'assets/svgs/delete.svg',
                width: 32,
                height: 32,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Trash is Empty',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              'Deleted recordings will appear here and can be restored within 30 days',
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingsList() {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: _trashedRecordings.length,
      itemBuilder: (context, index) {
        final recording = _trashedRecordings[index];
        return _buildRecordingItem(recording);
      },
    );
  }

  Widget _buildRecordingItem(Recording recording) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0D0D0D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF1A1A1A), width: 1),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Play button
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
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
                      // Title
                      Text(
                        recording.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),

                      // Duration and time
                      Row(
                        children: [
                          Text(
                            recording.duration,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            width: 3,
                            height: 3,
                            decoration: BoxDecoration(
                              color: Colors.grey[600],
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            recording.fullDateString,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Badges row
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          CommonWidgets.buildGlassBadge(
                            recording.type,
                            recording.type.toLowerCase() == 'client'
                                ? const Color(0xFF1E88E5)
                                : recording.type.toLowerCase() == 'personal'
                                ? const Color(0xFF9C27B0)
                                : const Color(0xFF4CAF50),
                          ),
                          CommonWidgets.buildGlassBadge(
                            recording.priority,
                            recording.priority.toLowerCase() == 'high'
                                ? const Color(0xFFE53935)
                                : recording.priority.toLowerCase() == 'medium'
                                ? const Color(0xFFFF9800)
                                : const Color(0xFF4CAF50),
                          ),
                          CommonWidgets.buildTextBadge(recording.language),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Status row
                      Row(
                        children: [
                          CommonWidgets.buildStatusItem(
                            Icons.check_circle,
                            'Transcript',
                            const Color(0xFF4CAF50),
                          ),
                          const SizedBox(width: 12),
                          CommonWidgets.buildStatusItem(
                            Icons.check_circle,
                            'Translated',
                            const Color(0xFF2196F3),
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
            const SizedBox(height: 12),

            // Action buttons row
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => _restoreRecording(recording),
                    child: Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF4CAF50),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.replay, color: Colors.white, size: 18),
                          SizedBox(width: 8),
                          Text(
                            'Restore',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => _permanentlyDeleteRecording(recording),
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE53935),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_forever,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
