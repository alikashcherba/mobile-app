import 'package:flutter/material.dart';
import 'package:brian_app/models/brain_script_ui.dart';
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/edge_faded_horizontal_strip.dart';

/// Горизонтальная полоса быстрых ответов в чате BrAIn.
class BrainQuickReplyChips extends StatelessWidget {
  const BrainQuickReplyChips({
    super.key,
    required this.chips,
    required this.onChipTap,
    this.stripHeight = 36,
    this.gapAboveInput = 10,
    this.scrollController,
  });

  final List<BrainChipOption> chips;
  final void Function(String sendValue) onChipTap;
  final double stripHeight;
  final double gapAboveInput;
  final ScrollController? scrollController;

  /// Создать / Редактировать / Удалить — одна строка, по 1/3 ширины.
  bool get _equalWidthRow =>
      chips.isNotEmpty && chips.every((c) => c.fullWidth);

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottomPad = gapAboveInput.h(context);
    final stripH = stripHeight.h(context);

    if (_equalWidthRow) {
      final gap = 6.w(context);
      return Padding(
        padding: EdgeInsets.fromLTRB(
          2.w(context),
          0,
          2.w(context),
          bottomPad,
        ),
        child: SizedBox(
          height: stripH,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < chips.length; i++) ...[
                if (i > 0) SizedBox(width: gap),
                Expanded(
                  child: _EqualShareChip(
                    chip: chips[i],
                    onTap: () => onChipTap(chips[i].sendValue),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final controller = scrollController ?? ScrollController();
    return Padding(
      padding: EdgeInsets.only(bottom: bottomPad),
      child: EdgeFadedHorizontalStrip(
        controller: controller,
        fadeColor: c.background,
        height: stripH,
        child: ListView.separated(
          controller: controller,
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 2.w(context)),
          itemCount: chips.length,
          separatorBuilder: (_, __) => SizedBox(width: 6.w(context)),
          itemBuilder: (context, i) {
            final chip = chips[i];
            final bg = chip.backgroundColor ??
                c.fillSubtle.withValues(alpha: 0.95);
            final fg = chip.labelColor ??
                c.textSecondary.withValues(alpha: 0.9);
            return Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  HapticService.instance.selectionClick();
                  onChipTap(chip.sendValue);
                },
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 14.w(context),
                    vertical: 6.h(context),
                  ),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    chip.label,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 12.sp(context),
                      fontWeight: FontWeight.w600,
                      color: fg,
                      height: 1.1,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EqualShareChip extends StatelessWidget {
  const _EqualShareChip({
    required this.chip,
    required this.onTap,
  });

  final BrainChipOption chip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = chip.backgroundColor ?? c.fillSubtle.withValues(alpha: 0.95);
    final fg = chip.labelColor ?? c.textSecondary.withValues(alpha: 0.9);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticService.instance.selectionClick();
          onTap();
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 8.w(context),
            vertical: 6.h(context),
          ),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(20),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              chip.label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 12.sp(context),
                fontWeight: FontWeight.w600,
                color: fg,
                height: 1.1,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
