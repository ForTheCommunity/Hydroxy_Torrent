import 'package:material_ui/material_ui.dart';
import 'package:hydroxy_cui/configs/extensions.dart';

class DeleteVerificationResult {
  final bool confirmed;
  final bool deleteFiles;

  const DeleteVerificationResult({
    required this.confirmed,
    required this.deleteFiles,
  });
}

/// Reusable Press-&-Hold safety verification dialog (just like Torrents Digger)
/// for destructive actions like removing torrents or deleting categories.
class DeleteVerificationDialog extends StatefulWidget {
  final String title;
  final String description;
  final String? deleteFilesLabel;
  final String holdButtonLabel;

  const DeleteVerificationDialog({
    super.key,
    required this.title,
    required this.description,
    this.deleteFilesLabel,
    this.holdButtonLabel = 'Press & Hold to Remove',
  });

  static Future<DeleteVerificationResult?> show(
    BuildContext context, {
    required String title,
    required String description,
    String? deleteFilesLabel = 'Also delete downloaded files from disk',
    String holdButtonLabel = 'Press & Hold to Remove',
  }) {
    return showDialog<DeleteVerificationResult>(
      context: context,
      builder: (_) => DeleteVerificationDialog(
        title: title,
        description: description,
        deleteFilesLabel: deleteFilesLabel,
        holdButtonLabel: holdButtonLabel,
      ),
    );
  }

  @override
  State<DeleteVerificationDialog> createState() =>
      _DeleteVerificationDialogState();
}

class _DeleteVerificationDialogState extends State<DeleteVerificationDialog> {
  bool _deleteFiles = false;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final dangerColor = colors.accentRedColor;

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
              widget.title,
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
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      content: SizedBox(
        width: 390,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                      widget.description,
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
            if (widget.deleteFilesLabel != null) ...[
              const SizedBox(height: 12),
              InkWell(
                onTap: () => setState(() => _deleteFiles = !_deleteFiles),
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
                          onChanged: (v) =>
                              setState(() => _deleteFiles = v ?? false),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.deleteFilesLabel!,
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
            ],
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
              'Press and hold the button below to confirm. Releasing early cancels the action.',
              style: TextStyle(
                color: colors.tableSecondaryTextColor,
                fontSize: 12,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            HoldToDeleteButton(
              dangerColor: dangerColor,
              label: widget.holdButtonLabel,
              onConfirmed: () {
                Navigator.of(context).pop(
                  DeleteVerificationResult(
                    confirmed: true,
                    deleteFiles: _deleteFiles,
                  ),
                );
              },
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
            onPressed: () => Navigator.of(context).pop(),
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

class HoldToDeleteButton extends StatefulWidget {
  final Color dangerColor;
  final String label;
  final String submittingLabel;
  final bool isSubmitting;
  final VoidCallback onConfirmed;

  const HoldToDeleteButton({
    super.key,
    required this.dangerColor,
    this.label = 'Press & Hold to Delete',
    this.submittingLabel = 'Deleting...',
    this.isSubmitting = false,
    required this.onConfirmed,
  });

  @override
  State<HoldToDeleteButton> createState() => _HoldToDeleteButtonState();
}

class _HoldToDeleteButtonState extends State<HoldToDeleteButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 1400),
        )..addStatusListener((status) {
          if (status == AnimationStatus.completed) {
            widget.onConfirmed();
          }
        });
  }

  @override
  void didUpdateWidget(covariant HoldToDeleteButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isSubmitting && !widget.isSubmitting) {
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dangerColor = widget.dangerColor;

    return GestureDetector(
      onTapDown: widget.isSubmitting ? null : (_) => _controller.forward(),
      onTapUp: widget.isSubmitting
          ? null
          : (_) {
              if (_controller.status != AnimationStatus.completed) {
                _controller.reverse();
              }
            },
      onTapCancel: widget.isSubmitting
          ? null
          : () {
              if (_controller.status != AnimationStatus.completed) {
                _controller.reverse();
              }
            },
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = _controller.value;
          final isHolding = progress > 0 && !widget.isSubmitting;

          return Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: dangerColor.withValues(
                alpha: (isHolding || widget.isSubmitting) ? 0.22 : 0.12,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: dangerColor.withValues(
                  alpha: (isHolding || widget.isSubmitting) ? 0.7 : 0.4,
                ),
                width: 1.5,
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Stack(
                fit: StackFit.expand,
                alignment: Alignment.center,
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: widget.isSubmitting ? 1.0 : progress,
                      heightFactor: 1.0,
                      child: Container(
                        color: dangerColor.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  if (widget.isSubmitting)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: dangerColor,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          widget.submittingLabel,
                          style: TextStyle(
                            color: dangerColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    )
                  else
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.touch_app_rounded,
                          size: 18,
                          color: dangerColor,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isHolding
                              ? 'Keep holding... ${(progress * 100).toInt()}%'
                              : widget.label,
                          style: TextStyle(
                            color: dangerColor,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
