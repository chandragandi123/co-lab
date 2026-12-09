import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colab_theme.dart';
import '../../../models/pixel_block.dart';
import '../../../models/student_profile.dart';
import '../../../repositories/colab_scope.dart';
import 'pixel_brand_tokens.dart';

/// Modal allowing builders to claim Pixel Wall space sized by their earned Sparks.
class ClaimPixelDialog extends StatefulWidget {
  const ClaimPixelDialog({
    super.key,
    required this.existingBlocks,
    required this.currentUser,
    required this.userSparks,
    this.initialX = 0,
    this.initialY = 0,
  });

  final List<PixelBlock> existingBlocks;
  final StudentProfile currentUser;
  final int userSparks;
  final int initialX;
  final int initialY;

  @override
  State<ClaimPixelDialog> createState() => _ClaimPixelDialogState();
}

class _ClaimPixelDialogState extends State<ClaimPixelDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _taglineController = TextEditingController();
  final _urlController = TextEditingController(text: 'https://');
  final _imageUrlController = TextEditingController();

  late int _x;
  late int _y;
  late int _width;
  late int _height;
  int _colorIndex = 0;
  int _iconIndex = 0;
  String _category = 'Campus App';
  bool _submitting = false;
  String? _error;

  int get _maxAllowedCells => PixelBlock.maxCellsForSparks(widget.userSparks);

  @override
  void initState() {
    super.initState();
    // Default to a starter size that fits the user's current Spark allowance.
    _width = _maxAllowedCells >= 6 ? 3 : 2;
    _height = _maxAllowedCells >= 6 ? 2 : 1;
    _x = widget.initialX.clamp(0, PixelBlock.gridColumns - _width);
    _y = widget.initialY.clamp(0, PixelBlock.gridRows - _height);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _taglineController.dispose();
    _urlController.dispose();
    _imageUrlController.dispose();
    super.dispose();
  }

  bool get _withinSparkLimit => (_width * _height) <= _maxAllowedCells;

  bool get _canPlace =>
      _withinSparkLimit &&
      PixelBlock.canPlace(
        x: _x,
        y: _y,
        width: _width,
        height: _height,
        existing: widget.existingBlocks,
      );

  PixelBlock _buildPreviewBlock() {
    return PixelBlock(
      id: 'preview',
      ownerId: widget.currentUser.uid,
      ownerName: widget.currentUser.name,
      title: _titleController.text.trim().isEmpty
          ? 'Your Brand'
          : _titleController.text.trim(),
      tagline: _taglineController.text.trim(),
      url: _urlController.text.trim(),
      category: _category,
      colorValue: PixelBrandTokens.palette[_colorIndex].toARGB32(),
      iconIndex: _iconIndex,
      x: _x,
      y: _y,
      width: _width,
      height: _height,
      imageUrl: _imageUrlController.text.trim(),
      earnedSparks: widget.userSparks,
      createdAt: DateTime.now(),
    );
  }

  Future<void> _claim() async {
    if (!_formKey.currentState!.validate() || !_canPlace || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ColabScope.of(context)
          .pixelRepository
          .claimBlock(_buildPreviewBlock());
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString().replaceFirst('Bad state: ', '');
          _submitting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final preview = _buildPreviewBlock();
    final hasSpaceCollision = !PixelBlock.canPlace(
      x: _x,
      y: _y,
      width: _width,
      height: _height,
      existing: widget.existingBlocks,
    );
    final neededSparks =
        PixelBlock.sparksRequiredForCells(preview.cellCount) - widget.userSparks;

    final String statusLabel;
    final Color statusColor;
    if (!_withinSparkLimit) {
      statusLabel = 'Need $neededSparks more spark${neededSparks == 1 ? '' : 's'} for ${_width}x$_height';
      statusColor = ColabTheme.rose;
    } else if (hasSpaceCollision) {
      statusLabel = 'Overlaps Existing Block';
      statusColor = ColabTheme.rose;
    } else {
      statusLabel = 'Ready to Claim';
      statusColor = ColabTheme.teal;
    }

    return AlertDialog(
      title: const Text('Claim Spark Pixel Space'),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Live Spark Allowance & Block Preview
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: statusColor),
                  ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: (_width * 22.0).clamp(44.0, 118.0),
                        height: (_height * 22.0).clamp(38.0, 78.0),
                        child: PixelBlockTile(block: preview),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              statusLabel,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: statusColor,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Pos ($_x, $_y) • ${_width}x$_height (${preview.pixelCount} px)',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            Text(
                              'Your Sparks: ${widget.userSparks} • Max: $_maxAllowedCells cells (${PixelBlock.maxPixelsForSparks(widget.userSparks)} px)',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                                color: scheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Coordinates & Size selectors
                Row(
                  children: [
                    Expanded(
                      child: _StepperField(
                        label: 'X (Col)',
                        value: _x,
                        min: 0,
                        max: PixelBlock.gridColumns - _width,
                        onChanged: (v) => setState(() => _x = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StepperField(
                        label: 'Y (Row)',
                        value: _y,
                        min: 0,
                        max: PixelBlock.gridRows - _height,
                        onChanged: (v) => setState(() => _y = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _StepperField(
                        label: 'Width',
                        value: _width,
                        min: 1,
                        max: 8,
                        onChanged: (v) => setState(() {
                          _width = v;
                          _x = _x.clamp(0, PixelBlock.gridColumns - _width);
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _StepperField(
                        label: 'Height',
                        value: _height,
                        min: 1,
                        max: 6,
                        onChanged: (v) => setState(() {
                          _height = v;
                          _y = _y.clamp(0, PixelBlock.gridRows - _height);
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _titleController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Project / Brand Title',
                    hintText: 'e.g. DevForge AI',
                  ),
                  validator: (v) =>
                      (v == null || v.trim().length < 2) ? 'Enter a project title' : null,
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _taglineController,
                  decoration: const InputDecoration(
                    labelText: 'Short Tagline',
                    hintText: 'What do students get when they tap?',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _urlController,
                  decoration: const InputDecoration(
                    labelText: 'Project / Website URL',
                    hintText: 'https://yourproject.com',
                  ),
                ),
                const SizedBox(height: 10),
                TextFormField(
                  controller: _imageUrlController,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Logo / Photo Image URL (Optional)',
                    hintText: 'https://.../logo.png',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: PixelBrandTokens.categories
                      .where((c) => c != 'All')
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _category = v);
                  },
                ),
                const SizedBox(height: 12),
                Text('Brand Color', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(PixelBrandTokens.palette.length, (i) {
                    final color = PixelBrandTokens.palette[i];
                    final selected = _colorIndex == i;
                    return InkWell(
                      onTap: () => setState(() => _colorIndex = i),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? Colors.white : Colors.transparent,
                            width: 2.5,
                          ),
                          boxShadow: selected
                              ? [BoxShadow(color: color, blurRadius: 6)]
                              : null,
                        ),
                        child: selected
                            ? const Icon(Icons.check, size: 15, color: Colors.white)
                            : null,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                Text('Logo Icon', style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(PixelBrandTokens.icons.length, (i) {
                    final selected = _iconIndex == i;
                    return ChoiceChip(
                      label: Icon(PixelBrandTokens.icons[i], size: 18),
                      selected: selected,
                      onSelected: (_) => setState(() => _iconIndex = i),
                    );
                  }),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    _error!,
                    style: TextStyle(color: scheme.error, fontSize: 12.5),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton.icon(
          onPressed: (_canPlace && !_submitting) ? _claim : null,
          icon: const Icon(Icons.local_fire_department_outlined, size: 17),
          label: Text('Claim ${preview.pixelCount} px'),
        ),
      ],
    );
  }
}

class _StepperField extends StatelessWidget {
  const _StepperField({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                Text(
                  '$value',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('stepper_${label.split(' ').first}_minus'),
            visualDensity: VisualDensity.compact,
            onPressed: value > min ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_rounded, size: 18),
          ),
          IconButton(
            key: Key('stepper_${label.split(' ').first}_plus'),
            visualDensity: VisualDensity.compact,
            onPressed: value < max ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}
