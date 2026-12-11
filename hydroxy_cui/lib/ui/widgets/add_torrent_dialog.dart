import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hydroxy_cui/backend/hydroxy_backend.dart';
import 'package:hydroxy_cui/configs/extensions.dart';
import 'package:hydroxy_cui/models/models.dart';
import 'package:hydroxy_cui/state/torrents_bloc/torrents_bloc.dart';

enum AddTorrentSourceMode { magnet, torrentFile }

class AddTorrentDialog extends StatefulWidget {
  final String? initialStorage;
  final String? initialCategory;
  final AddTorrentSourceMode? initialMode;

  const AddTorrentDialog({
    super.key,
    this.initialStorage,
    this.initialCategory,
    this.initialMode,
  });

  static Future<bool?> show(
    BuildContext context, {
    String? initialStorage,
    String? initialCategory,
    AddTorrentSourceMode? initialMode,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => AddTorrentDialog(
        initialStorage: initialStorage,
        initialCategory: initialCategory,
        initialMode: initialMode,
      ),
    );
  }

  @override
  State<AddTorrentDialog> createState() => _AddTorrentDialogState();
}

class _AddTorrentDialogState extends State<AddTorrentDialog> {
  final TextEditingController _magnetController = TextEditingController();
  final TextEditingController _pathController = TextEditingController();
  final TextEditingController _categoryController = TextEditingController();

  late AddTorrentSourceMode _mode;
  PickedTorrentFile? _pickedBytesFile;
  List<StorageTargetModel> _storages = [];
  String _selectedStorage = 'default';
  bool _sequential = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final backend = context.read<HydroxyBackend>();
    _mode = widget.initialMode ??
        (backend.supportsMagnet
            ? AddTorrentSourceMode.magnet
            : AddTorrentSourceMode.torrentFile);
    if (!backend.supportsMagnet) {
      _mode = AddTorrentSourceMode.torrentFile;
    }

    if (widget.initialStorage != null &&
        widget.initialStorage!.trim().isNotEmpty) {
      _selectedStorage = widget.initialStorage!.trim();
    }
    if (widget.initialCategory != null &&
        widget.initialCategory!.trim().isNotEmpty) {
      _categoryController.text = widget.initialCategory!.trim();
    } else if (!backend.supportsCategoryManagement) {
      _categoryController.text = 'Uncategorized';
    }

    _loadStorages();
  }

  @override
  void dispose() {
    _magnetController.dispose();
    _pathController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  Future<void> _loadStorages() async {
    try {
      final items = await context.read<HydroxyBackend>().getStorages();
      if (mounted && items.isNotEmpty) {
        setState(() {
          _storages = items;
          final hasSelected = items.any((s) => s.name == _selectedStorage);
          if (!hasSelected) {
            _selectedStorage = items.first.name;
          }
          final current = items.firstWhere((s) => s.name == _selectedStorage);
          if (_categoryController.text.trim().isEmpty &&
              current.categories.isNotEmpty) {
            _categoryController.text = current.categories.first;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _browseFile() async {
    final backend = context.read<HydroxyBackend>();
    if (backend.supportsFileBytesPicker) {
      final picked = await backend.pickTorrentFileBytes();
      if (picked != null && mounted) {
        setState(() {
          _pickedBytesFile = picked;
          _pathController.text = picked.fileName;
          _errorMessage = null;
        });
      }
    } else if (backend.supportsNativeFilePicker) {
      final picked = await backend.pickTorrentFilePath();
      if (picked != null && picked.trim().isNotEmpty && mounted) {
        setState(() {
          _pickedBytesFile = null;
          _pathController.text = picked.trim();
          _errorMessage = null;
        });
      }
    }
  }

  Future<void> _submit() async {
    final backend = context.read<HydroxyBackend>();
    final rawCategory = _categoryController.text.trim();
    final category = rawCategory.isEmpty
        ? (backend.supportsCategoryManagement ? '' : 'Uncategorized')
        : rawCategory;

    if (category.isEmpty) {
      setState(() {
        _errorMessage =
            'Category is required (choose an existing one or type a new folder name).';
      });
      return;
    }

    if (_mode == AddTorrentSourceMode.magnet) {
      final magnetText = _magnetController.text.trim();
      if (magnetText.isEmpty) {
        setState(() {
          _errorMessage = 'Please paste a magnet:? URI.';
        });
        return;
      }

      setState(() {
        _isSubmitting = true;
        _errorMessage = null;
      });

      final err = await backend.addMagnet(
        magnetUri: magnetText,
        storage: _selectedStorage,
        category: category,
        sequential: _sequential,
      );

      if (!mounted) return;
      if (err == null) {
        context.read<TorrentsBloc>().add(const TorrentsEvent.fetch());
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _isSubmitting = false;
          _errorMessage = err;
        });
      }
      return;
    }

    // Torrent File mode
    if (_pickedBytesFile != null) {
      setState(() {
        _isSubmitting = true;
        _errorMessage = null;
      });
      final err = await backend.addTorrentBytes(
        fileName: _pickedBytesFile!.fileName,
        bytes: _pickedBytesFile!.bytes,
        storage: _selectedStorage,
        category: category,
        sequential: _sequential,
      );
      if (!mounted) return;
      if (err == null) {
        context.read<TorrentsBloc>().add(const TorrentsEvent.fetch());
        Navigator.of(context).pop(true);
      } else {
        setState(() {
          _isSubmitting = false;
          _errorMessage = err;
        });
      }
      return;
    }

    final path = _pathController.text.trim();
    if (path.isEmpty) {
      setState(() {
        _errorMessage =
            (backend.supportsNativeFilePicker || backend.supportsFileBytesPicker)
                ? 'Please select a .torrent file.'
                : 'Please enter a .torrent file path.';
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final err = await backend.addTorrentFile(
      filePath: path,
      storage: _selectedStorage,
      category: category,
      sequential: _sequential,
    );

    if (!mounted) return;

    if (err == null) {
      context.read<TorrentsBloc>().add(const TorrentsEvent.fetch());
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _isSubmitting = false;
        _errorMessage = err;
      });
    }
  }

  Widget _buildModeTab({
    required AddTorrentSourceMode mode,
    required IconData icon,
    required String label,
  }) {
    final colors = context.appColors;
    final selected = _mode == mode;
    return Expanded(
      child: InkWell(
        onTap: _isSubmitting
            ? null
            : () => setState(() {
                  _mode = mode;
                  _errorMessage = null;
                }),
        borderRadius: BorderRadius.circular(5),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? colors.accentBlueColor.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(
              color: selected
                  ? colors.accentBlueColor
                  : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 15,
                color: selected
                    ? colors.accentBlueColor
                    : colors.tableSecondaryTextColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected
                      ? colors.tablePrimaryTextColor
                      : colors.tableSecondaryTextColor,
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final backend = context.read<HydroxyBackend>();
    final storageNames = _storages.isNotEmpty
        ? _storages.map((s) => s.name).toList()
        : <String>['default'];

    final currentStorageModel = _storages.where(
      (s) => s.name == _selectedStorage,
    );
    final knownCategories = currentStorageModel.isNotEmpty
        ? currentStorageModel.first.categories
        : const <String>[];
    final canPickFile =
        backend.supportsNativeFilePicker || backend.supportsFileBytesPicker;

    return AlertDialog(
      backgroundColor: colors.popupMenuBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: colors.popupMenuBorderColor),
      ),
      title: Row(
        children: [
          Icon(
            Icons.add_circle_outline_rounded,
            color: colors.accentGreenColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Text(
            backend.supportsMagnet ? 'Add Torrent' : 'Add Torrent File',
            style: TextStyle(
              color: colors.tablePrimaryTextColor,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (backend.supportsMagnet) ...[
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: colors.searchBarBackgroundColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: colors.searchBarBorderColor),
                  ),
                  child: Row(
                    children: [
                      _buildModeTab(
                        mode: AddTorrentSourceMode.magnet,
                        icon: Icons.link_rounded,
                        label: 'Magnet Link',
                      ),
                      const SizedBox(width: 4),
                      _buildModeTab(
                        mode: AddTorrentSourceMode.torrentFile,
                        icon: Icons.upload_file_rounded,
                        label: '.torrent File',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: colors.badgeErrorBackgroundColor,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: colors.accentRedColor.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Text(
                    _errorMessage!,
                    style: TextStyle(
                      color: colors.accentRedColor,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
              if (_mode == AddTorrentSourceMode.magnet) ...[
                Text(
                  'Magnet URI (one per line)',
                  style: TextStyle(
                    color: colors.tableSecondaryTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _magnetController,
                  enabled: !_isSubmitting,
                  minLines: 2,
                  maxLines: 4,
                  style: TextStyle(
                    color: colors.tablePrimaryTextColor,
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: 'magnet:?xt=urn:btih:...',
                    hintStyle: TextStyle(
                      color: colors.searchBarHintColor,
                      fontSize: 12,
                    ),
                    filled: true,
                    fillColor: colors.searchBarBackgroundColor,
                    contentPadding: const EdgeInsets.all(10),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(
                        color: colors.searchBarBorderColor,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(6),
                      borderSide: BorderSide(
                        color: colors.searchBarActiveBorderColor,
                      ),
                    ),
                  ),
                ),
              ] else ...[
                Text(
                  'Torrent File (.torrent)',
                  style: TextStyle(
                    color: colors.tableSecondaryTextColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                if (canPickFile) ...[
                  OutlinedButton.icon(
                    onPressed: _isSubmitting ? null : _browseFile,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.tablePrimaryTextColor,
                      backgroundColor: colors.searchBarBackgroundColor,
                      side: BorderSide(color: colors.searchBarBorderColor),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                    icon: Icon(
                      Icons.folder_open_rounded,
                      size: 18,
                      color: colors.accentAmberColor,
                    ),
                    label: Text(
                      _pathController.text.trim().isEmpty
                          ? 'Browse .torrent file'
                          : _pathController.text
                              .trim()
                              .split(RegExp(r'[\\/]'))
                              .last,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: _pathController,
                    enabled: !_isSubmitting,
                    style: TextStyle(
                      color: colors.tablePrimaryTextColor,
                      fontSize: 13,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: '/path/to/file.torrent',
                      hintStyle: TextStyle(
                        color: colors.searchBarHintColor,
                        fontSize: 12,
                      ),
                      filled: true,
                      fillColor: colors.searchBarBackgroundColor,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 10,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(
                          color: colors.searchBarBorderColor,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(6),
                        borderSide: BorderSide(
                          color: colors.searchBarActiveBorderColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 14),
              Text(
                'Storage Target',
                style: TextStyle(
                  color: colors.tableSecondaryTextColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                isExpanded: true,
                initialValue: storageNames.contains(_selectedStorage)
                    ? _selectedStorage
                    : storageNames.first,
                dropdownColor: colors.popupMenuBackgroundColor,
                style: TextStyle(
                  color: colors.tablePrimaryTextColor,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: colors.searchBarBackgroundColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 9,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: colors.searchBarBorderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(
                      color: colors.searchBarActiveBorderColor,
                    ),
                  ),
                ),
                items: storageNames
                    .map(
                      (s) => DropdownMenuItem(
                        value: s,
                        child: Text(s, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: _isSubmitting
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() {
                            _selectedStorage = val;
                            final target = _storages.where(
                              (s) => s.name == val,
                            );
                            if (target.isNotEmpty &&
                                target.first.categories.isNotEmpty) {
                              _categoryController.text =
                                  target.first.categories.first;
                            }
                          });
                        }
                      },
              ),
              const SizedBox(height: 14),
              Text(
                'Category Subfolder',
                style: TextStyle(
                  color: colors.tableSecondaryTextColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _categoryController,
                enabled: !_isSubmitting,
                style: TextStyle(
                  color: colors.tablePrimaryTextColor,
                  fontSize: 13,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  hintText: 'e.g. Linux/ISOs',
                  hintStyle: TextStyle(
                    color: colors.searchBarHintColor,
                    fontSize: 12,
                  ),
                  filled: true,
                  fillColor: colors.searchBarBackgroundColor,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: colors.searchBarBorderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(
                      color: colors.searchBarActiveBorderColor,
                    ),
                  ),
                ),
              ),
              if (knownCategories.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: knownCategories.take(8).map((cat) {
                    return ActionChip(
                      visualDensity: VisualDensity.compact,
                      backgroundColor: colors.dataCardBackgroundColor,
                      side: BorderSide(color: colors.dividerColor),
                      label: Text(
                        cat,
                        style: TextStyle(
                          color: colors.tableSecondaryTextColor,
                          fontSize: 11,
                        ),
                      ),
                      onPressed: _isSubmitting
                          ? null
                          : () {
                              setState(() {
                                _categoryController.text = cat;
                                _errorMessage = null;
                              });
                            },
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 10),
              InkWell(
                onTap: _isSubmitting
                    ? null
                    : () => setState(() => _sequential = !_sequential),
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: Checkbox(
                          value: _sequential,
                          activeColor: colors.accentGreenColor,
                          onChanged: _isSubmitting
                              ? null
                              : (v) =>
                                  setState(() => _sequential = v ?? false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Download sequentially (first-to-last pieces)',
                        style: TextStyle(
                          color: colors.tablePrimaryTextColor,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting
              ? null
              : () => Navigator.of(context).pop(false),
          child: Text(
            'Cancel',
            style: TextStyle(color: colors.tableSecondaryTextColor),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accentGreenColor,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          onPressed: _isSubmitting ? null : _submit,
          child: _isSubmitting
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(
                  _mode == AddTorrentSourceMode.magnet
                      ? 'Add Magnet'
                      : 'Add Torrent',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}
