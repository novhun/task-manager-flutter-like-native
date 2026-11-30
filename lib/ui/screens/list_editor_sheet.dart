import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/platform_adaptive.dart';
import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../../app/theme/liquid_glass.dart';
import '../../models/task_list.dart';
import '../../state/task_manager_controller.dart';

/// Modal sheet to create, customize, or delete a custom project/list.
class ListEditorSheet extends StatefulWidget {
  const ListEditorSheet({
    super.key,
    required this.isIOS,
    required this.controller,
    this.existingList,
  });

  final bool isIOS;
  final TaskManagerController controller;
  final TaskList? existingList;

  @override
  State<ListEditorSheet> createState() => _ListEditorSheetState();
}

class _ListEditorSheetState extends State<ListEditorSheet> {
  late final TextEditingController _nameController;
  late String _iconKey;
  late int _colorValue;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingList?.name ?? '',
    );
    _iconKey = widget.existingList?.iconKey ?? 'list';
    _colorValue =
        widget.existingList?.colorValue ?? AppColors.listSwatches.first.colorValue;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    if (name.isEmpty || _saving) return;

    setState(() => _saving = true);
    AdaptivePlatform.mediumHaptic(widget.controller);
    final saved = await widget.controller.saveList(
      id: widget.existingList?.id,
      name: name,
      iconKey: _iconKey,
      colorValue: _colorValue,
    );
    if (mounted) {
      Navigator.of(context).pop(saved);
    }
  }

  Future<void> _deleteList() async {
    final existing = widget.existingList;
    if (existing == null) return;

    final confirmed = await AdaptivePlatform.showConfirmDialog(
      context: context,
      isIOS: widget.isIOS,
      title: 'Delete "${existing.name}"?',
      message:
          'Tasks inside this list will remain safe and move to your Inbox.',
      confirmLabel: 'Delete List',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    await widget.controller.deleteList(existing);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AdaptiveColorTokens.of(context, isIOS: widget.isIOS);
    final accent = Color(_colorValue);
    final canSave = _nameController.text.trim().isNotEmpty && !_saving;

    final content = ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      children: [
        // Live List Icon Preview + Name Input
        _GlassOrCard(
          isIOS: widget.isIOS,
          tokens: tokens,
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              LiquidGlassIconBadge(
                isIOS: widget.isIOS,
                icon: AppIcons.forListKey(_iconKey, isIOS: widget.isIOS),
                color: accent,
                size: 72,
                iconSize: 34,
                borderRadius: widget.isIOS ? null : BorderRadius.circular(22),
              ),
              const SizedBox(height: 16),
              if (widget.isIOS)
                CupertinoTextField(
                  controller: _nameController,
                  autofocus: widget.existingList == null,
                  textAlign: TextAlign.center,
                  placeholder: 'List Name',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: tokens.textPrimary,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.isLiquidGlass
                        ? tokens.background.withValues(alpha: 0.45)
                        : tokens.background,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  onChanged: (_) => setState(() {}),
                )
              else
                TextField(
                  controller: _nameController,
                  autofocus: widget.existingList == null,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                  decoration: InputDecoration(
                    hintText: 'List Name',
                    filled: true,
                    fillColor: tokens.elevatedSurface.withValues(alpha: 0.45),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Color Palette
        _GlassOrCard(
          isIOS: widget.isIOS,
          tokens: tokens,
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 14,
            runSpacing: 14,
            alignment: WrapAlignment.center,
            children: [
              for (final swatch in AppColors.listSwatches)
                GestureDetector(
                  onTap: () => setState(() => _colorValue = swatch.colorValue),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Color(swatch.colorValue),
                      shape: BoxShape.circle,
                      border: _colorValue == swatch.colorValue
                          ? Border.all(
                              color: tokens.textPrimary,
                              width: 3,
                            )
                          : null,
                    ),
                    child: _colorValue == swatch.colorValue
                        ? Icon(
                            widget.isIOS
                                ? CupertinoIcons.checkmark
                                : Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Icon Grid
        _GlassOrCard(
          isIOS: widget.isIOS,
          tokens: tokens,
          padding: const EdgeInsets.all(16),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: [
              for (final option in AppIcons.listOptions)
                GestureDetector(
                  onTap: () => setState(() => _iconKey = option.key),
                  child: tokens.isLiquidGlass
                      ? LiquidGlassSurface(
                          borderRadius: BorderRadius.circular(14),
                          blurSigma: 16,
                          tintColor: _iconKey == option.key ? accent : null,
                          tintOpacity: _iconKey == option.key
                              ? (tokens.isDark ? 0.38 : 0.28)
                              : (tokens.isDark ? 0.34 : 0.56),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(
                              option.resolve(isIOS: widget.isIOS),
                              color: _iconKey == option.key
                                  ? accent
                                  : tokens.textSecondary,
                              size: 22,
                            ),
                          ),
                        )
                      : AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: _iconKey == option.key
                                ? accent.withValues(alpha: 0.2)
                                : tokens.background,
                            borderRadius: BorderRadius.circular(12),
                            border: _iconKey == option.key
                                ? Border.all(color: accent, width: 1.8)
                                : null,
                          ),
                          child: Icon(
                            option.resolve(isIOS: widget.isIOS),
                            color: _iconKey == option.key
                                ? accent
                                : tokens.textSecondary,
                            size: 22,
                          ),
                        ),
                ),
            ],
          ),
        ),

        if (widget.existingList != null) ...[
          const SizedBox(height: 20),
          if (widget.isIOS)
            CupertinoButton(
              color: tokens.cardSurface,
              borderRadius: BorderRadius.circular(12),
              onPressed: _deleteList,
              child: Text(
                'Delete List',
                style: TextStyle(
                  color: tokens.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            )
          else
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: tokens.danger,
                side: BorderSide(color: tokens.danger),
              ),
              onPressed: _deleteList,
              icon: const Icon(Icons.delete_outline_rounded),
              label: const Text('Delete List'),
            ),
        ],
      ],
    );

    if (widget.isIOS) {
      final safeBody = SafeArea(child: content);
      return CupertinoPageScaffold(
        backgroundColor:
            tokens.isLiquidGlass ? Colors.transparent : tokens.background,
        navigationBar: CupertinoNavigationBar(
          middle: Text(widget.existingList == null ? 'New List' : 'Edit List'),
          backgroundColor: tokens.isLiquidGlass
              ? (tokens.isDark
                  ? const Color(0x880D1220)
                  : const Color(0x99F3F6FC))
              : null,
          leading: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          trailing: CupertinoButton(
            padding: EdgeInsets.zero,
            onPressed: canSave ? _save : null,
            child: Text(
              'Done',
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: canSave ? tokens.primary : tokens.textTertiary,
              ),
            ),
          ),
        ),
        child: tokens.isLiquidGlass
            ? LiquidGlassBackdrop(child: safeBody)
            : safeBody,
      );
    }

    return Scaffold(
      backgroundColor:
          tokens.isLiquidGlass ? Colors.transparent : tokens.background,
      appBar: AppBar(
        backgroundColor: tokens.isLiquidGlass ? Colors.transparent : null,
        surfaceTintColor: tokens.isLiquidGlass ? Colors.transparent : null,
        title: Text(widget.existingList == null ? 'New List' : 'Edit List'),
        leading: Padding(
          padding: const EdgeInsets.only(left: 8),
          child: LiquidGlassIconButton(
            isIOS: false,
            icon: Icons.close_rounded,
            tooltip: 'Close',
            onTap: () => Navigator.of(context).pop(),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton(
              onPressed: canSave ? _save : null,
              child: const Text('Save'),
            ),
          ),
        ],
      ),
      body: tokens.isLiquidGlass ? LiquidGlassBackdrop(child: content) : content,
    );
  }
}

class _GlassOrCard extends StatelessWidget {
  const _GlassOrCard({
    required this.isIOS,
    required this.tokens,
    required this.padding,
    required this.child,
  });

  final bool isIOS;
  final AdaptiveColorTokens tokens;
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (tokens.isLiquidGlass) {
      return LiquidGlassSurface(
        borderRadius: BorderRadius.circular(isIOS ? 18 : 20),
        blurSigma: 20,
        tintOpacity: tokens.isDark ? 0.42 : 0.64,
        padding: padding,
        child: child,
      );
    }
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: tokens.cardSurface,
        borderRadius: BorderRadius.circular(isIOS ? 14 : 18),
      ),
      child: child,
    );
  }
}
