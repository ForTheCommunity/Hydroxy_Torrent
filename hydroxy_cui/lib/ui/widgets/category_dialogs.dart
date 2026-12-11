import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hydroxy_cui/backend/hydroxy_backend.dart';
import 'package:hydroxy_cui/configs/extensions.dart';
import 'package:hydroxy_cui/state/torrents_bloc/torrents_bloc.dart';
import 'package:hydroxy_cui/ui/widgets/delete_verification_dialog.dart';

class CategoryDialogs {
  /// Shows a dialog to create a new category (or nested subcategory under [parentCategory])
  /// inside [storage]. Returns the created full category path on success, or `null` if cancelled.
  static Future<String?> showCreateCategory(
    BuildContext context, {
    required String storage,
    String? parentCategory,
    int maxDepth = 3,
  }) {
    return showDialog<String>(
      context: context,
      builder: (_) => _CreateCategoryDialog(
        storage: storage,
        parentCategory: parentCategory,
        maxDepth: maxDepth,
      ),
    );
  }

  /// Shows a confirmation dialog to delete [category] from [storage].
  /// Returns `true` if deleted, or `false`/`null` if cancelled.
  static Future<bool?> showDeleteCategory(
    BuildContext context, {
    required String storage,
    required String category,
    required int torrentCount,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => _DeleteCategoryDialog(
        storage: storage,
        category: category,
        torrentCount: torrentCount,
      ),
    );
  }
}

class _CreateCategoryDialog extends StatefulWidget {
  final String storage;
  final String? parentCategory;
  final int maxDepth;

  const _CreateCategoryDialog({
    required this.storage,
    this.parentCategory,
    required this.maxDepth,
  });

  @override
  State<_CreateCategoryDialog> createState() => _CreateCategoryDialogState();
}

class _CreateCategoryDialogState extends State<_CreateCategoryDialog> {
  final TextEditingController _controller = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _fullCategoryPath() {
    final input = _controller.text.trim().replaceAll('\\', '/');
    final cleanInput = input.replaceAll(RegExp(r'^/+|/+$'), '');
    final parent = widget.parentCategory?.trim() ?? '';
    if (parent.isEmpty) return cleanInput;
    if (cleanInput.isEmpty) return parent;
    return '$parent/$cleanInput';
  }

  Future<void> _submit() async {
    final fullPath = _fullCategoryPath();
    final segments = fullPath
        .split('/')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (_controller.text.trim().isEmpty || segments.isEmpty) {
      setState(() => _errorMessage = 'Category name cannot be empty.');
      return;
    }

    if (segments.length > widget.maxDepth) {
      setState(
        () => _errorMessage =
            'Nesting depth (${segments.length}) exceeds max depth (${widget.maxDepth}).',
      );
      return;
    }

    for (final seg in segments) {
      if (seg.startsWith('.')) {
        setState(
          () => _errorMessage = 'Category folder "$seg" cannot start with a dot.',
        );
        return;
      }
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final err = await context.read<HydroxyBackend>().createCategory(
      storage: widget.storage,
      category: fullPath,
    );

    if (!mounted) return;

    if (err == null) {
      context.read<TorrentsBloc>().add(const TorrentsEvent.fetch());
      Navigator.of(context).pop(fullPath);
    } else {
      setState(() {
        _isSubmitting = false;
        _errorMessage = err;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final parent = widget.parentCategory?.trim() ?? '';
    final isSubcategory = parent.isNotEmpty;

    return AlertDialog(
      backgroundColor: colors.popupMenuBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: colors.popupMenuBorderColor),
      ),
      title: Row(
        children: [
          Icon(
            Icons.create_new_folder_outlined,
            color: colors.accentBlueColor,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isSubcategory ? 'New Subcategory' : 'New Category',
              style: TextStyle(
                color: colors.tablePrimaryTextColor,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 390,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: colors.dataCardBackgroundColor,
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: colors.dividerColor),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.dns_rounded,
                    size: 14,
                    color: colors.accentPurpleColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isSubcategory
                          ? '${widget.storage} / $parent / ...'
                          : '${widget.storage} / ...',
                      style: TextStyle(
                        color: colors.tableSecondaryTextColor,
                        fontSize: 12,
                        fontFamily: 'monospace',
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: colors.badgeErrorBackgroundColor,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: colors.accentRedColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: colors.accentRedColor, fontSize: 12),
                ),
              ),
            ],
            TextField(
              controller: _controller,
              autofocus: true,
              enabled: !_isSubmitting,
              onSubmitted: (_) => _submit(),
              style: TextStyle(
                color: colors.tablePrimaryTextColor,
                fontSize: 13,
              ),
              decoration: InputDecoration(
                isDense: true,
                hintText: isSubcategory
                    ? 'e.g. Season 1'
                    : 'e.g. Linux or Movies/Sci-Fi',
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
            const SizedBox(height: 8),
            Text(
              'Use "/" for nested folders (max depth: ${widget.maxDepth}).',
              style: TextStyle(
                color: colors.tableSecondaryTextColor,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(),
          child: Text(
            'Cancel',
            style: TextStyle(color: colors.tableSecondaryTextColor),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: colors.accentBlueColor,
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
              : const Text(
                  'Create',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
        ),
      ],
    );
  }
}

class _DeleteCategoryDialog extends StatefulWidget {
  final String storage;
  final String category;
  final int torrentCount;

  const _DeleteCategoryDialog({
    required this.storage,
    required this.category,
    required this.torrentCount,
  });

  @override
  State<_DeleteCategoryDialog> createState() => _DeleteCategoryDialogState();
}

class _DeleteCategoryDialogState extends State<_DeleteCategoryDialog> {
  bool _deleteFiles = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  Future<void> _submit() async {
    if (_isSubmitting) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final err = await context.read<HydroxyBackend>().deleteCategory(
      storage: widget.storage,
      category: widget.category,
      removeTorrents: true,
      deleteFiles: _deleteFiles,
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

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final dangerColor = colors.accentRedColor;

    final description = widget.torrentCount > 0
        ? 'Deleting "${widget.storage}/${widget.category}" will remove ${widget.torrentCount} active torrent(s) inside this category and any nested subcategories.'
        : 'Deleting "${widget.storage}/${widget.category}" will remove this category folder (0 active torrents).';

    return AlertDialog(
      backgroundColor: colors.popupMenuBackgroundColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.popupMenuBorderColor),
      ),
      titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      contentPadding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
      actionsPadding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: dangerColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: dangerColor.withValues(alpha: 0.3)),
            ),
            child: Icon(
              Icons.delete_forever_rounded,
              color: dangerColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Delete Category',
              style: TextStyle(
                color: colors.tablePrimaryTextColor,
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.close_rounded,
              color: colors.tableSecondaryTextColor.withValues(alpha: 0.7),
              size: 20,
            ),
            tooltip: 'Close',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
            onPressed: _isSubmitting
                ? null
                : () => Navigator.of(context).pop(false),
          ),
        ],
      ),
      content: SizedBox(
        width: 390,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_errorMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(10),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colors.badgeErrorBackgroundColor,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: dangerColor.withValues(alpha: 0.5),
                  ),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: dangerColor, fontSize: 12),
                ),
              ),
            ],
            // Warning Description Banner
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: dangerColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: dangerColor.withValues(alpha: 0.22),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: dangerColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      description,
                      style: TextStyle(
                        color: colors.tablePrimaryTextColor,
                        fontSize: 12.5,
                        height: 1.35,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _isSubmitting
                  ? null
                  : () => setState(() => _deleteFiles = !_deleteFiles),
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      height: 20,
                      child: Checkbox(
                        value: _deleteFiles,
                        activeColor: dangerColor,
                        onChanged: _isSubmitting
                            ? null
                            : (v) => setState(() => _deleteFiles = v ?? false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Also permanently delete downloaded folder & files from disk',
                        style: TextStyle(
                          color: _deleteFiles
                              ? dangerColor
                              : colors.tablePrimaryTextColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Safety Confirmation',
              style: TextStyle(
                color: colors.tablePrimaryTextColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Press and hold the button below to permanently delete. Releasing early cancels the deletion.',
              style: TextStyle(
                color: colors.tableSecondaryTextColor,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            HoldToDeleteButton(
              dangerColor: dangerColor,
              isSubmitting: _isSubmitting,
              onConfirmed: _submit,
            ),
          ],
        ),
      ),
      actions: [
        Center(
          child: TextButton(
            style: TextButton.styleFrom(
              backgroundColor: colors.dataCardBackgroundColor,
              padding: const EdgeInsets.symmetric(
                horizontal: 24,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: colors.dividerColor),
              ),
            ),
            onPressed: _isSubmitting
                ? null
                : () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: colors.tableSecondaryTextColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
