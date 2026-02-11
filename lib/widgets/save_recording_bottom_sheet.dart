import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../services/recording_service.dart';
import '../bloc/folders/folders_bloc.dart';

class FolderItem {
  final String id;
  final String name;
  final String subtitle;
  final Color color;

  FolderItem({
    required this.id,
    required this.name,
    this.subtitle = 'Recordings',
    this.color = const Color(0xFF99A1AF),
  });
}

class SaveRecordingBottomSheet extends StatefulWidget {
  final String duration;
  final List<FolderItem> folders;
  final String? audioFilePath;
  final Function(
    String folderName,
    String folderId,
    String title,
    String type,
    String language,
    String priority,
  )?
  onSave;

  const SaveRecordingBottomSheet({
    super.key,
    required this.duration,
    required this.folders,
    this.audioFilePath,
    this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required String duration,
    required List<FolderItem> folders,
    String? audioFilePath,
    Function(
      String folderName,
      String folderId,
      String title,
      String type,
      String language,
      String priority,
    )?
    onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => SaveRecordingBottomSheet(
        duration: duration,
        folders: folders,
        audioFilePath: audioFilePath,
        onSave: onSave,
      ),
    );
  }

  @override
  State<SaveRecordingBottomSheet> createState() =>
      _SaveRecordingBottomSheetState();
}

class _SaveRecordingBottomSheetState extends State<SaveRecordingBottomSheet> {
  // 0: folder selection, 1: recording details
  int _currentStep = 0;
  bool _isCreatingFolder = false;
  bool _isLoadingFolderCreation = false;

  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _newFolderController = TextEditingController();
  final TextEditingController _titleController = TextEditingController();

  FolderItem? _selectedFolder;
  String _selectedType = 'Client';
  String _newFolderType = 'Personal'; // For new folder creation (must match backend)
  String _selectedLanguage = 'English';
  String _selectedPriority = 'Medium';

  @override
  void initState() {
    super.initState();
    // Fetch folders from API when bottom sheet opens
    Future.microtask(() {
      context.read<FoldersBloc>().add(const GetFolders());
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _newFolderController.dispose();
    _titleController.dispose();
    super.dispose();
  }



  void _selectFolder(FolderItem folder) {
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedFolder = folder;
      _currentStep = 1;
    });
  }

  void _createNewFolder() async {
    if (_newFolderController.text.isEmpty) return;
    
    setState(() {
      _isLoadingFolderCreation = true;
    });

    FocusScope.of(context).unfocus();

    // Use FoldersBloc to create folder
    context.read<FoldersBloc>().add(
      CreateFolder(
        title: _newFolderController.text,
        type: _newFolderType,
        onSuccess: (result) async {
          if (!mounted) return;

          print('Folder creation API response: $result');

          // Extract the API folder ID from nested data structure
          String? apiFolderId;
          if (result['data'] != null && result['data']['_id'] != null) {
            apiFolderId = result['data']['_id'];
            print('Using API folder ID: $apiFolderId');
          }

          // Also create in local RecordingService for local storage
          final recordingService = RecordingService.instance;
          final createdFolder = await recordingService.createFolder(
            _newFolderController.text,
          );

          // Use API ID if available, otherwise use local ID
          final newFolder = FolderItem(
            id: apiFolderId ?? createdFolder.id,
            name: _newFolderController.text,
          );

          print('New folder created with ID: ${newFolder.id}');

          setState(() {
            _selectedFolder = newFolder;
            _currentStep = 1;
            _isCreatingFolder = false;
            _isLoadingFolderCreation = false;
            _newFolderController.clear();
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Folder "${_newFolderController.text}" created successfully'),
              backgroundColor: Colors.green,
            ),
          );
        },
        onError: (error) {
          if (!mounted) return;
          
          setState(() {
            _isLoadingFolderCreation = false;
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: $error'),
              backgroundColor: Colors.red,
            ),
          );
        },
      ),
    );
  }

  void _saveRecording() {
    if (_selectedFolder != null) {
      // Call onSave callback - upload will be handled in home_screen after saving
      widget.onSave?.call(
        _selectedFolder!.name,
        _selectedFolder!.id,
        _titleController.text,
        _selectedType,
        _selectedLanguage,
        _selectedPriority,
      );

      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.6,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Container(
          decoration: const BoxDecoration(
            color: Color(0xFF08080A),
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [Expanded(child: _buildCurrentStep(scrollController))],
          ),
        );
      },
    );
  }

  Widget _buildCurrentStep(ScrollController scrollController) {
    switch (_currentStep) {
      case 0:
        return _buildFolderSelectionStep(scrollController);
      case 1:
        return _buildRecordingDetailsStep(scrollController);
      default:
        return _buildFolderSelectionStep(scrollController);
    }
  }

  // Step 0: Folder Selection (with create folder toggle)
  Widget _buildFolderSelectionStep(ScrollController scrollController) {
    return BlocBuilder<FoldersBloc, FoldersState>(
      builder: (context, state) {
        // Convert API folders to FolderItem list
        final apiFolders = state.folders.map((folder) {
          final folderId = folder['_id']?.toString() ?? folder['id']?.toString() ?? '';
          final folderName = folder['title']?.toString() ?? folder['name']?.toString() ?? 'Unnamed Folder';
          // Get recording count from audioIds array length
          final audioIds = folder['audioIds'];
          final recordingCount = audioIds is List ? audioIds.length : (folder['recordingCount'] ?? folder['recording_count'] ?? 0);
          
          return FolderItem(
            id: folderId,
            name: folderName,
            subtitle: '$recordingCount recording${recordingCount != 1 ? 's' : ''}',
          );
        }).toList();

        // Filter folders based on search query
        final displayFolders = _searchController.text.isEmpty
            ? apiFolders
            : apiFolders.where((folder) => 
                folder.name.toLowerCase().contains(_searchController.text.toLowerCase())
              ).toList();

        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: Column(
            children: [
              // Header
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Save Recording',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Duration: ${widget.duration}',
                          style: TextStyle(color: Colors.grey[600], fontSize: 14),
                        ),
                      ],
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Divider(),
              // Select or Create Folder
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Select or Create Folder',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Toggle between Create New Folder button or input field
                    if (_isCreatingFolder) ...[
                      // Folder name input
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A2A2A),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: TextField(
                          controller: _newFolderController,
                          autofocus: true,
                          onChanged: (value) {
                            setState(() {}); // Trigger rebuild for button color
                          },
                          style: const TextStyle(color: Colors.white, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Enter folder name...',
                            hintStyle: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 14,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Folder type dropdown
                      Container(
                        height: 50,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFF2A2A2A),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: _newFolderType,
                            isExpanded: true,
                            dropdownColor: const Color(0xFF2A2A2A),
                            icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            items: const [
                              DropdownMenuItem(
                                value: 'Personal',
                                child: Row(
                                  children: [
                                    Icon(Icons.person, color: Colors.white, size: 18),
                                    SizedBox(width: 8),
                                    Text('Personal'),
                                  ],
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'Client',
                                child: Row(
                                  children: [
                                    Icon(Icons.business_center, color: Colors.white, size: 18),
                                    SizedBox(width: 8),
                                    Text('Client'),
                                  ],
                                ),
                              ),
                              DropdownMenuItem(
                                value: 'Company',
                                child: Row(
                                  children: [
                                    Icon(Icons.business, color: Colors.white, size: 18),
                                    SizedBox(width: 8),
                                    Text('Company'),
                                  ],
                                ),
                              ),
                            ],
                            onChanged: (String? newValue) {
                              if (newValue != null) {
                                setState(() {
                                  _newFolderType = newValue;
                                });
                              }
                            },
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      // Cancel and Continue buttons
                      Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _isCreatingFolder = false;
                                  _newFolderController.clear();
                                });
                              },
                              child: Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2A2A2A),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: const Center(
                                  child: Text(
                                    'Cancel',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: GestureDetector(
                              onTap: _isLoadingFolderCreation ? null : _createNewFolder,
                              child: Container(
                                height: 44,
                                decoration: BoxDecoration(
                                  color: _newFolderController.text.isEmpty || _isLoadingFolderCreation
                                      ? const Color(0xFF3A3A3A)
                                      : const Color(0xFFFFFFFF),
                                  borderRadius: BorderRadius.circular(22),
                                ),
                                child: Center(
                                  child: _isLoadingFolderCreation
                                      ? const SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : Text(
                                          'Continue',
                                          style: TextStyle(
                                            color: _newFolderController.text.isEmpty
                                                ? Colors.grey
                                                : Colors.black,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ] else ...[
                      // Create New Folder button
                      GestureDetector(
                        onTap: () {
                          setState(() {
                            _isCreatingFolder = true;
                          });
                        },
                        child: Container(
                          width: double.infinity,
                          height: 50,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(25),
                            border: Border.all(color: Colors.grey[700]!, width: 1),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.add, color: Colors.black, size: 20),
                              SizedBox(width: 8),
                              Text(
                                'Create New Folder',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    // Search
                    Container(
                      height: 44,
                      decoration: BoxDecoration(
                        color: const Color(0xFF2A2A2A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: TextField(
                        controller: _searchController,
                        onChanged: (query) {
                          setState(() {}); // Trigger rebuild to filter
                        },
                        style: const TextStyle(color: Colors.white, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Search folders...',
                          hintStyle: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: Colors.grey[600],
                            size: 20,
                          ),
                          border: InputBorder.none,
                          contentPadding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Folders list with loading/empty states
              Expanded(
                child: state.status == FoldersStatus.loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFFFB2C36),
                        ),
                      )
                    : displayFolders.isEmpty
                        ? Center(
                            child: Text(
                              _searchController.text.isEmpty
                                  ? 'No folders yet'
                                  : 'No folders found',
                              style: TextStyle(
                                color: Colors.grey[600],
                                fontSize: 14,
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollController,
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            itemCount: displayFolders.length,
                            itemBuilder: (context, index) {
                              final folder = displayFolders[index];
                              return _buildFolderListItem(folder);
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFolderListItem(FolderItem folder) {
    return GestureDetector(
      onTap: () => _selectFolder(folder),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: folder.color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: SvgPicture.asset(
                  'assets/svgs/folder.svg',
                  width: 20,
                  height: 20,
                  colorFilter: ColorFilter.mode(folder.color, BlendMode.srcIn),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    folder.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    folder.subtitle,
                    style: TextStyle(color: Colors.grey[600], fontSize: 12),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
          ],
        ),
      ),
    );
  }

  // Step 1: Recording Details
  Widget _buildRecordingDetailsStep(ScrollController scrollController) {
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: SingleChildScrollView(
        controller: scrollController,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                IconButton(
                  onPressed: () {
                    setState(() {
                      _currentStep = 0;
                    });
                  },
                  icon: const Icon(Icons.chevron_left, color: Colors.white),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Save Recording',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        'Duration: ${widget.duration}',
                        style: TextStyle(color: Colors.grey[600], fontSize: 14),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ],
            ),
            const SizedBox(height: 24),
            // Recording Details section
            const Text(
              'Recording Details',
              style: TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            // Saving to folder
            _buildSelectedFolderDisplay(),
            const SizedBox(height: 16),
            // Recording Title
            const Text(
              'Recording Title',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 8),
            Container(
              height: 50,
              decoration: BoxDecoration(
                color: const Color(0xFF2A2A2A),
                borderRadius: BorderRadius.circular(10),
              ),
              child: TextField(
                controller: _titleController,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'e.g., Client Meeting Notes',
                  hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Recording Type
            const Text(
              'Recording Type',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const SizedBox(height: 8),
            _buildDropdown(
              value: _selectedType,
              items: [
                'Client',
                'Personal',
                'Company',
              ],
              onChanged: (value) {
                setState(() {
                  _selectedType = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            // Transcript Language
            Row(
              children: [
                Icon(Icons.language, color: Colors.grey[600], size: 16),
                const SizedBox(width: 4),
                const Text(
                  'Transcript Language',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildDropdown(
              value: _selectedLanguage,
              items: ['English', 'Hindi', 'Gujarati', 'Telugu'],
              onChanged: (value) {
                setState(() {
                  _selectedLanguage = value!;
                });
              },
            ),
            const SizedBox(height: 16),
            // Priority
            Row(
              children: [
                Icon(Icons.star_outline, color: Colors.grey[600], size: 16),
                const SizedBox(width: 4),
                const Text(
                  'Priority',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                _buildPriorityChip('Low', _selectedPriority == 'Low'),
                const SizedBox(width: 8),
                _buildPriorityChip('Medium', _selectedPriority == 'Medium'),
                const SizedBox(width: 8),
                _buildPriorityChip('High', _selectedPriority == 'High'),
              ],
            ),
            const SizedBox(height: 24),
            // Save Recording button
            GestureDetector(
              onTap: _saveRecording,
              child: Container(
                width: double.infinity,
                height: 53,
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
                child: const Center(
                  child: Text(
                    'Save Recording',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedFolderDisplay() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: const Color(0xFF99A1AF).withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: SvgPicture.asset(
                'assets/svgs/folder.svg',
                width: 20,
                height: 20,
                colorFilter: const ColorFilter.mode(
                  Color(0xFFFFFFFF),
                  BlendMode.srcIn,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saving to',
                style: TextStyle(color: Colors.grey[600], fontSize: 12),
              ),
              Text(
                _selectedFolder?.name ?? '',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String value,
    required List<String> items,
    required Function(String?) onChanged,
  }) {
    return Container(
      height: 50,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF2A2A2A),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: const Color(0xFF2A2A2A),
          icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
          style: const TextStyle(color: Colors.white, fontSize: 14),
          items: items.map((item) {
            return DropdownMenuItem(value: item, child: Text(item));
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _buildPriorityChip(String label, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedPriority = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFF0B100).withOpacity(0.3)
              : const Color(0xFFF0B100).withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? const Color(0xFFF0B100) : Colors.grey,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
