import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/utils/challenge_judges.dart';
import 'package:brian_app/utils/responsive.dart';

/// Диаметр круга судьи (dp → [.w]/[.h] в build), как в блоке выбора.
const double kJudgesBlockCircleDp = 56;

/// Ширина подписи под кругом (как в [JudgesBlock]).
const double kJudgesBlockLabelWidthDp = kJudgesBlockCircleDp + 8;

/// Блок судей: фиксированные слоты (5), кнопка «добавить», при повторном тапе — красная подсветка и иконка удаления.
class JudgesBlock extends StatefulWidget {
  final Map<String, dynamic> challenge;
  final VoidCallback? onJudgesChanged;
  final void Function(int slotIndex) onAddJudge;
  final bool showError;
  final double errorPulse;

  const JudgesBlock({
    super.key,
    required this.challenge,
    this.onJudgesChanged,
    required this.onAddJudge,
    this.showError = false,
    this.errorPulse = 0,
  });

  @override
  State<JudgesBlock> createState() => _JudgesBlockState();
}

class _JudgesBlockState extends State<JudgesBlock> {
  int? _selectedJudgeIndex;

  @override
  void initState() {
    super.initState();
    final raw = widget.challenge['judges'];
    if (raw is! List || raw.length != kMaxJudgeSlots) {
      widget.challenge['judges'] = normalizeJudgesToSlots(raw);
    }
  }

  @override
  void didUpdateWidget(JudgesBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.challenge, widget.challenge)) {
      final raw = widget.challenge['judges'];
      if (raw is! List || raw.length != kMaxJudgeSlots) {
        widget.challenge['judges'] = normalizeJudgesToSlots(raw);
      }
    }
  }

  void _removeJudgeAt(int slotIndex) {
    final raw = widget.challenge['judges'];
    if (raw is! List) return;
    if (raw.length != kMaxJudgeSlots) {
      final slots = normalizeJudgesToSlots(raw);
      if (countValidJudgeSlots(slots) <= 1) return;
      slots[slotIndex] = null;
      widget.challenge['judges'] = slots;
    } else {
      var valid = 0;
      for (var i = 0; i < kMaxJudgeSlots; i++) {
        final e = raw[i];
        if (e is Map<String, dynamic> && e['name'] != null) valid++;
      }
      if (valid <= 1) return;
      raw[slotIndex] = null;
    }
    setState(() => _selectedJudgeIndex = null);
    widget.onJudgesChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListenableBuilder(
      listenable: UsersData.userProfileUiRevision,
      builder: (context, _) {
        final slots = normalizeJudgesToSlots(widget.challenge['judges']);
        final validCount = countValidJudgeSlots(slots);
        final missingRequired =
            widget.showError ? (2 - validCount).clamp(0, 2) : 0;
        var highlightedEmptySeen = 0;

        return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          for (int i = 0; i < kMaxJudgeSlots; i++)
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: slots[i] != null
                    ? KeyedSubtree(
                        key: ValueKey(
                            'judge_${UsersData.mergeJudgeWithLiveProfile(slots[i]!)['name']}_$i'),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: Builder(
                            builder: (context) {
                              final merged = UsersData.mergeJudgeWithLiveProfile(
                                  slots[i]!);
                              final photoUrl =
                                  (merged['photoUrl'] as String?)?.trim();
                              return _buildJudgeCircle(
                                context: context,
                                name: merged['name'] as String? ?? '',
                                avatarColor: merged['avatarColor'] != null
                                    ? Color(merged['avatarColor'] as int)
                                    : c.primary,
                                photoUrl: photoUrl != null && photoUrl.isNotEmpty
                                    ? photoUrl
                                    : null,
                                isSelected: _selectedJudgeIndex == i,
                                onTap: () {
                                  setState(() {
                                    _selectedJudgeIndex =
                                        _selectedJudgeIndex == i ? null : i;
                                  });
                                },
                                onRemoveTap: () => _removeJudgeAt(i),
                                c: c,
                              );
                            },
                          ),
                        ),
                      )
                    : KeyedSubtree(
                        key: ValueKey('add_$i'),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: _buildAddJudgeCircle(
                            context,
                            c,
                            () => widget.onAddJudge(i),
                            showError: highlightedEmptySeen++ < missingRequired,
                            errorPulse: widget.errorPulse,
                          ),
                        ),
                      ),
              ),
            ),
        ],
      ),
    );
      },
    );
  }

  Widget _buildJudgeCircle({
    required BuildContext context,
    required String name,
    required Color avatarColor,
    String? photoUrl,
    required bool isSelected,
    required VoidCallback onTap,
    required VoidCallback onRemoveTap,
    required AppColors c,
  }) {
    final dia = kJudgesBlockCircleDp.w(context);
    final letter = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final url = photoUrl?.trim();
    final hasPhoto = url != null && url.isNotEmpty;
    final letterColor = isSelected
        ? Colors.white
        : (avatarColor.computeLuminance() > 0.58
            ? c.textPrimary
            : Colors.white);
    final shadow = [
      BoxShadow(
        color: Colors.black.withValues(alpha: 0.12),
        blurRadius: 8,
        offset: const Offset(0, 2),
        spreadRadius: 0,
      ),
    ];

    final Widget circleFill;
    if (hasPhoto) {
      circleFill = Container(
        width: dia,
        height: dia,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: isSelected
              ? Border.all(color: const Color(0xFFE53935), width: 3)
              : null,
          boxShadow: shadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => ColoredBox(
            color: avatarColor,
            child: Center(
              child: Text(
                letter,
                style: TextStyle(
                  fontFamily: 'Moscow Sans',
                  fontSize: 22.sp(context),
                  fontWeight: FontWeight.w700,
                  color: letterColor,
                ),
              ),
            ),
          ),
        ),
      );
    } else {
      circleFill = Container(
        width: dia,
        height: dia,
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFE53935) : avatarColor,
          shape: BoxShape.circle,
          boxShadow: shadow,
        ),
        child: Center(
          child: Text(
            letter,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 22.sp(context),
              fontWeight: FontWeight.w700,
              color: letterColor,
            ),
          ),
        ),
      );
    }

    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              circleFill,
              if (isSelected)
                Positioned(
                  right: -4,
                  bottom: -4,
                  child: GestureDetector(
                    onTap: onRemoveTap,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: c.surface,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                      child: AppSvgIcon(
                        path: AppIcons.deleteLight,
                        size: 18.w(context),
                        color: Colors.red.shade400,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          SizedBox(height: 6.h(context)),
          SizedBox(
            width: kJudgesBlockLabelWidthDp.w(context),
            child: Text(
              name,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 11.sp(context),
                fontWeight: FontWeight.w600,
                color: c.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddJudgeCircle(
    BuildContext context,
    AppColors c,
    VoidCallback onTap, {
    required bool showError,
    required double errorPulse,
  }) {
    const errorRed = Color(0xFFE53935);
    final pulse = showError ? errorPulse.clamp(0.0, 1.0) : 0.0;
    final borderColor = Color.lerp(Colors.transparent, errorRed, pulse)!;
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: kJudgesBlockCircleDp.w(context),
            height: kJudgesBlockCircleDp.h(context),
            decoration: BoxDecoration(
              color: c.fillSubtle,
              shape: BoxShape.circle,
              border: Border.all(color: borderColor, width: 1.4),
              boxShadow: c.cardShadowWithDepth,
            ),
            child: Center(
              child: AppSvgIcon(
                path: AppIcons.normalPlusLight,
                size: 26.w(context),
                color: c.primary,
              ),
            ),
          ),
          SizedBox(height: 6.h(context)),
          SizedBox(
            width: kJudgesBlockLabelWidthDp.w(context),
            child: Text(
              'Add',
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 11.sp(context),
                fontWeight: FontWeight.w600,
                color: c.textTertiary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
