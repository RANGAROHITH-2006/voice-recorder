import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audioplayers/audioplayers.dart';
import '../widgets/save_recording_bottom_sheet.dart';
import '../services/recording_service.dart';
import '../services/user_preferences_service.dart';
import '../bloc/audio/audio_bloc.dart';

enum RecordingState { idle, recording, paused, completed }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  RecordingState _recordingState = RecordingState.idle;
  int _seconds = 0;
  int _minutes = 0;
  Timer? _timer;
  late AnimationController _waveController;
  String? _profileImageUrl;
  bool _isLoadingProfile = true;

  // Audio recorder
  final AudioRecorder _audioRecorder = AudioRecorder();
  String? _currentRecordingPath;

  // Audio player for preview
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlayingPreview = false;
  Duration _previewPosition = Duration.zero;
  Duration _previewDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _setupAudioPlayer();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final userData = await UserPreferencesService.getUserData();
    if (mounted) {
      setState(() {
        _profileImageUrl = userData['profileImageUrl'];
        _isLoadingProfile = false;
      });
    }
  }

  void _setupAudioPlayer() {
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlayingPreview = state == PlayerState.playing;
        });
      }
    });

    _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) {
        setState(() {
          _previewPosition = position;
        });
      }
    });

    _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() {
          _previewDuration = duration;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _waveController.dispose();
    _audioRecorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  String get _timerText {
    final mins = _minutes.toString().padLeft(2, '0');
    final secs = _seconds.toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() {
        _seconds++;
        if (_seconds >= 60) {
          _seconds = 0;
          _minutes++;
        }
      });
    });
  }

  void _stopTimer() {
    _timer?.cancel();
  }

  void _resetTimer() {
    _seconds = 0;
    _minutes = 0;
  }

  Future<void> _startRecording() async {
    // Request permission first
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Microphone permission is required to record'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    try {
      // Generate recording path
      _currentRecordingPath = await RecordingService.instance
          .generateRecordingPath();

      // Start recording
      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
        ),
        path: _currentRecordingPath!,
      );

      setState(() {
        _recordingState = RecordingState.recording;
        _waveController.repeat();
      });
      _startTimer();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start recording: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _pauseRecording() async {
    try {
      await _audioRecorder.pause();
      setState(() {
        _recordingState = RecordingState.paused;
        _waveController.stop();
      });
      _stopTimer();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to pause recording: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _resumeRecording() async {
    try {
      await _audioRecorder.resume();
      setState(() {
        _recordingState = RecordingState.recording;
        _waveController.repeat();
      });
      _startTimer();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to resume recording: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _stopRecording() async {
    try {
      final path = await _audioRecorder.stop();
      if (path != null) {
        _currentRecordingPath = path;
        RecordingService.instance.setTempRecordingPath(path);

        // Set preview duration from recording time
        _previewDuration = Duration(minutes: _minutes, seconds: _seconds);
      }
      setState(() {
        _recordingState = RecordingState.completed;
        _waveController.stop();
      });
      _stopTimer();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to stop recording: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _discardRecording() async {
    // Stop preview if playing
    await _audioPlayer.stop();
    _previewPosition = Duration.zero;

    // Discard the temp recording file
    await RecordingService.instance.discardTempRecording();
    _currentRecordingPath = null;

    setState(() {
      _recordingState = RecordingState.idle;
      _waveController.reset();
    });
    _resetTimer();
  }

  // Preview playback methods
  Future<void> _togglePreviewPlayback() async {
    if (_isPlayingPreview) {
      await _audioPlayer.pause();
    } else {
      if (_currentRecordingPath != null) {
        final file = File(_currentRecordingPath!);
        if (await file.exists()) {
          await _audioPlayer.play(DeviceFileSource(_currentRecordingPath!));
        }
      }
    }
  }

  Future<void> _seekPreview(double value) async {
    final position = Duration(milliseconds: value.toInt());
    await _audioPlayer.seek(position);
  }

  Future<void> _skipPreviewBackward() async {
    final newPosition = _previewPosition - const Duration(seconds: 10);
    await _audioPlayer.seek(
      newPosition < Duration.zero ? Duration.zero : newPosition,
    );
  }

  Future<void> _skipPreviewForward() async {
    final newPosition = _previewPosition + const Duration(seconds: 10);
    if (newPosition < _previewDuration) {
      await _audioPlayer.seek(newPosition);
    } else {
      await _audioPlayer.seek(_previewDuration);
    }
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  int get _totalSeconds => _minutes * 60 + _seconds;

  void _saveRecording() {
    // Show save recording bottom sheet
    final duration = _timerText;
    final durationInSeconds = _totalSeconds;
    final recordingPath = _currentRecordingPath;

    // Get folders from service
    final folders = RecordingService.instance.folders
        .map(
          (f) => FolderItem(
            id: f.id,
            name: f.name,
            subtitle:
                '${RecordingService.instance.getFolderRecordingCount(f.id)} Recordings',
          ),
        )
        .toList();

    SaveRecordingBottomSheet.show(
      context,
      duration: duration,
      folders: folders,
      audioFilePath: recordingPath,
      onSave: (folderName, folderId, title, type, language, priority) async {
        if (recordingPath != null) {
          // Find the folder ID
          var folder = RecordingService.instance.folders
              .where((f) => f.name == folderName)
              .firstOrNull;

          // If folder doesn't exist (shouldn't happen but safety check), create it
          if (folder == null && RecordingService.instance.folders.isNotEmpty) {
            folder = RecordingService.instance.folders.first;
          } else if (folder == null) {
            // Create the folder if it somehow doesn't exist
            folder = await RecordingService.instance.createFolder(folderName);
          }

          // Save the recording and get the saved recording with final path
          final savedRecording = await RecordingService.instance.saveRecording(
            tempFilePath: recordingPath,
            title: title.isNotEmpty ? title : 'New Recording',
            folderName: folderName,
            folderId: folder.id,
            durationInSeconds: durationInSeconds,
            type: type,
            language: language,
            priority: priority,
          );

          // Upload the audio file using the FINAL path from saved recording
          if (mounted) {
            context.read<AudioBloc>().add(
              UploadAudio(
                folderId: folderId,
                audioFilePath: savedRecording.filePath,
                priority: priority.toLowerCase(),
                language: language,
                title: title.isNotEmpty ? title : 'New Recording',
                type: type,
                fileName: '${savedRecording.title}.m4a',
                onSuccess: (response) {
                  print('Audio uploaded successfully: $response');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Recording saved and uploaded successfully!'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  }
                },
                onError: (error) {
                  print('Error uploading audio: $error');
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Recording saved locally. Upload failed: $error'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                },
              ),
            );
          }
        }

        // Handle save logic here
        setState(() {
          _recordingState = RecordingState.idle;
          _waveController.reset();
        });
        _resetTimer();
      },
    );
  }

  String get _statusTitle {
    switch (_recordingState) {
      case RecordingState.idle:
        return 'Voice Recorder';
      case RecordingState.recording:
        return 'Recording...';
      case RecordingState.paused:
        return 'Recording Paused';
      case RecordingState.completed:
        return 'Recording Completed';
    }
  }

  String get _statusSubtitle {
    switch (_recordingState) {
      case RecordingState.idle:
        return 'Tap the button to start recording';
      case RecordingState.recording:
      case RecordingState.paused:
        return 'Tap to pause or stop';
      case RecordingState.completed:
        return 'Save or discard your recording';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: const Color(0xFF000000),
      body: SafeArea(
        child: Column(
          children: [
            buildCustomHeader(context),
            const Spacer(flex: 2),

            // Show preview interface when completed, otherwise show recording controls
            if (_recordingState == RecordingState.completed)
              _buildPreviewInterface()
            else ...[
              // Record button
              _buildRecordButton(),
              const SizedBox(height: 24),
              // Timer
              Text(
                _timerText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 48,
                  fontWeight: FontWeight.w300,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 20),
              // Waveform visualization
              _buildWaveform(),
              const SizedBox(height: 30),
              // Status text
              Text(
                _statusTitle,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _statusSubtitle,
                style: const TextStyle(color: Colors.grey, fontSize: 14),
              ),
            ],

            const Spacer(flex: 2),
            // Bottom action buttons
            _buildBottomButtons(),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget buildCustomHeader(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.only(left: 16, right: 16),
      color: const Color(0xFF000000),
      child: Row(
        children: [
          // Profile image
          GestureDetector(
            onTap: () {
              context.push('/profile');
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(shape: BoxShape.circle),
              child: ClipOval(
                child: _isLoadingProfile
                    ? const Center(
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : (_profileImageUrl != null && _profileImageUrl!.isNotEmpty)
                        ? Image.network(
                            _profileImageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              return Image.asset(
                                'assets/images/profile.png',
                                fit: BoxFit.cover,
                              );
                            },
                          )
                        : Image.asset(
                            'assets/images/profile.png',
                            fit: BoxFit.cover,
                          ),
              ),
            ),
          ),

          const SizedBox(width: 12),

          // Title
          const Expanded(
            child: Text(
              'Voice Recorder',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),

          // Delete/Trash
          GestureDetector(
            onTap: () {
              context.push('/trash');
            },
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: SvgPicture.asset(
                'assets/svgs/delete.svg',
                width: 18,
                height: 18,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),

          // List
          GestureDetector(
            onTap: () {
              context.push('/my-folders');
            },
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: SvgPicture.asset(
                'assets/svgs/list.svg',
                width: 18,
                height: 18,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordButton() {
    return GestureDetector(
      onTap: () {
        if (_recordingState == RecordingState.idle) {
          _startRecording();
        }
      },
      child: Container(
        width: 140,
        height: 140,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: const Color(0xFFE53935),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE53935).withOpacity(0.4),
              blurRadius: 30,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Center(
          child: Container(
            width: 120,
            height: 120,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFE53935),
              border: Border.all(
                color: Colors.white.withOpacity(0.2),
                width: 3,
              ),
            ),
            child: const Icon(Icons.mic, color: Colors.white, size: 50),
          ),
        ),
      ),
    );
  }

  Widget _buildWaveform() {
    return SizedBox(
      height: 40,
      width: 280,
      child: _recordingState == RecordingState.recording
          ? AnimatedBuilder(
              animation: _waveController,
              builder: (context, child) {
                return CustomPaint(
                  size: const Size(280, 40),
                  painter: WaveformPainter(
                    progress: _waveController.value,
                    isActive: true,
                  ),
                );
              },
            )
          : CustomPaint(
              size: const Size(280, 40),
              painter: WaveformPainter(
                progress: 0,
                isActive: false,
                isPaused:
                    _recordingState == RecordingState.paused ||
                    _recordingState == RecordingState.completed,
              ),
            ),
    );
  }

  Widget _buildPreviewInterface() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        children: [
          // Record button (non-clickable, just visual)
          Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFE53935),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFE53935).withOpacity(0.4),
                  blurRadius: 30,
                  spreadRadius: 5,
                ),
              ],
            ),
            child: Center(
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFFE53935),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.2),
                    width: 3,
                  ),
                ),
                child: const Icon(Icons.mic, color: Colors.white, size: 50),
              ),
            ),
          ),
          const SizedBox(height: 60),

          // Progress bar with time
          Column(
            children: [
              SliderTheme(
                data: SliderThemeData(
                  trackHeight: 3,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 6,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 12,
                  ),
                ),
                child: Slider(
                  value: _previewPosition.inMilliseconds.toDouble(),
                  max: _previewDuration.inMilliseconds > 0
                      ? _previewDuration.inMilliseconds.toDouble()
                      : 1,
                  onChanged: _seekPreview,
                  activeColor: const Color(0xFFE53935),
                  inactiveColor: Colors.grey[800],
                ),
              ),

              // Time indicators
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _formatDuration(_previewPosition),
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                    Text(
                      _formatDuration(_previewDuration),
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Playback controls
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Speed selector
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                
                child: const Text(
                  '1x',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
              const Spacer(),

              // Rewind 10s button
              IconButton(
                onPressed: _skipPreviewBackward,
                icon: const Icon(
                  Icons.replay_10,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),

              // Play/Pause button
              GestureDetector(
                onTap: _togglePreviewPlayback,
                child: Container(
                  width: 52,
                  height: 52,
                  child: Icon(
                    _isPlayingPreview ? Icons.pause : Icons.play_arrow,
                    color: Colors.white,
                    size: 48,
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Forward 10s button
              IconButton(
                onPressed: _skipPreviewForward,
                icon: const Icon(
                  Icons.forward_10,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const Spacer(),
              const SizedBox(width: 40), // Balance the speed selector
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButtons() {
    if (_recordingState == RecordingState.idle) {
      return StartRecordingButton(onTap: _startRecording);
    } else {
      return RecordingActionButtons(
        recordingState: _recordingState,
        onPause: _pauseRecording,
        onResume: _resumeRecording,
        onStop: _stopRecording,
        onDiscard: _discardRecording,
        onSave: _saveRecording,
      );
    }
  }
}

// Start Recording Button Widget
class StartRecordingButton extends StatelessWidget {
  final VoidCallback onTap;

  const StartRecordingButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          height: 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                Color(0xFFFB2C36), // light red
                Color(0xFFC10007), // dark red
              ],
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
      ),
    );
  }
}

// Recording Action Buttons Widget (Pause/Resume, Stop, Trash, Save)
class RecordingActionButtons extends StatelessWidget {
  final RecordingState recordingState;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onStop;
  final VoidCallback onDiscard;
  final VoidCallback onSave;

  const RecordingActionButtons({
    super.key,
    required this.recordingState,
    required this.onPause,
    required this.onResume,
    required this.onStop,
    required this.onDiscard,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          // Left button (Pause/Resume/Trash)
          Expanded(
            child: _buildActionButton(
              context: context,
              isOutlined: true,
              svgPath: _leftButtonSvg,
              label: _leftButtonLabel,
              onTap: _leftButtonAction,
            ),
          ),
          const SizedBox(width: 16),
          // Right button (Stop/Save)
          Expanded(
            child: _buildActionButton(
              context: context,
              isOutlined: false,
              svgPath: _rightButtonSvg,
              label: _rightButtonLabel,
              onTap: _rightButtonAction,
            ),
          ),
        ],
      ),
    );
  }

  String get _leftButtonSvg {
    switch (recordingState) {
      case RecordingState.recording:
        return 'assets/svgs/pause.svg';
      case RecordingState.paused:
        return 'assets/svgs/resume.svg';
      case RecordingState.completed:
        return 'assets/svgs/delete.svg';
      default:
        return 'assets/svgs/pause.svg';
    }
  }

  String get _leftButtonLabel {
    switch (recordingState) {
      case RecordingState.recording:
        return 'Pause';
      case RecordingState.paused:
        return 'Resume';
      case RecordingState.completed:
        return 'Trash';
      default:
        return 'Pause';
    }
  }

  VoidCallback get _leftButtonAction {
    switch (recordingState) {
      case RecordingState.recording:
        return onPause;
      case RecordingState.paused:
        return onResume;
      case RecordingState.completed:
        return onDiscard;
      default:
        return onPause;
    }
  }

  String get _rightButtonSvg {
    switch (recordingState) {
      case RecordingState.completed:
        return 'assets/svgs/save.svg';
      default:
        return 'assets/svgs/square.svg';
    }
  }

  String get _rightButtonLabel {
    switch (recordingState) {
      case RecordingState.completed:
        return 'Save Recording';
      default:
        return 'Stop';
    }
  }

  VoidCallback get _rightButtonAction {
    switch (recordingState) {
      case RecordingState.completed:
        return onSave;
      default:
        return onStop;
    }
  }

  Widget _buildActionButton({
    required BuildContext context,
    required bool isOutlined,
    required String svgPath,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 55,
        decoration: BoxDecoration(
          color: isOutlined ? const Color(0xFF18181B) : null,
          gradient: isOutlined
              ? null
              : const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(0xFFFB2C36), // light red
                    Color(0xFFC10007), // dark red
                  ],
                ),
          borderRadius: BorderRadius.circular(25),
        ),

        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              svgPath,
              width: 18,
              height: 18,
              colorFilter: ColorFilter.mode(
                isOutlined ? Colors.white : Colors.white,
                BlendMode.srcIn,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Waveform Painter
class WaveformPainter extends CustomPainter {
  final double progress;
  final bool isActive;
  final bool isPaused;

  WaveformPainter({
    required this.progress,
    required this.isActive,
    this.isPaused = false,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    final centerY = size.height / 2;

    if (isPaused) {
      // Draw dotted line when paused
      const dotSpacing = 8.0;
      const dotRadius = 2.0;
      for (double x = 0; x < size.width; x += dotSpacing) {
        canvas.drawCircle(
          Offset(x, centerY),
          dotRadius,
          paint..color = Colors.grey[600]!,
        );
      }
    } else if (isActive) {
      // Draw animated waveform when recording
      const barWidth = 3.0;
      const barSpacing = 4.0;
      final totalBars = (size.width / (barWidth + barSpacing)).floor();

      for (int i = 0; i < totalBars; i++) {
        final x = i * (barWidth + barSpacing);
        final phase = (i / totalBars) * 2 * math.pi + (progress * 4 * math.pi);
        final random = math.sin(i * 0.5) * 0.3 + 0.7;
        final amplitude = (math.sin(phase) * 0.5 + 0.5) * random;
        final barHeight = 4 + (amplitude * 30);

        canvas.drawLine(
          Offset(x, centerY - barHeight / 2),
          Offset(x, centerY + barHeight / 2),
          paint..color = const Color(0xFFFFFFFF),
        );
      }
    } else {
      // Draw static waveform when idle
      const barWidth = 3.0;
      const barSpacing = 4.0;
      final totalBars = (size.width / (barWidth + barSpacing)).floor();

      for (int i = 0; i < totalBars; i++) {
        final x = i * (barWidth + barSpacing);
        final random = math.sin(i * 0.8) * 0.5 + 0.5;
        final barHeight = 4 + (random * 25);

        canvas.drawLine(
          Offset(x, centerY - barHeight / 2),
          Offset(x, centerY + barHeight / 2),
          paint..color = const Color(0xFFFFFFFF),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant WaveformPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isActive != isActive ||
        oldDelegate.isPaused != isPaused;
  }
}
