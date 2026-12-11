import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';

/// Поиск при выборе друга (высота 45): по умолчанию овал как в шапке; [rectangular] — как поле ввода.
/// [surface] + тень (та же при фокусе, чтобы не было сдвига вёрстки).
class ChallengeSearchOvalField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final String hintText;

  /// null → [AppColors.surface]
  final Color? fillColor;

  /// Справа внутри овала (например счётчик слотов).
  final Widget? trailing;

  /// Без тени (пикер судей и т.п.).
  final bool flat;

  /// true — скруглённый прямоугольник ([AppTokens.inputFieldBorderRadius]), напр. пикер друзей-судей.
  final bool rectangular;

  static const double height = 45.0;

  const ChallengeSearchOvalField({
    super.key,
    required this.controller,
    this.focusNode,
    this.onChanged,
    this.hintText = '',
    this.fillColor,
    this.trailing,
    this.flat = false,
    this.rectangular = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    final br = rectangular
        ? AppTokens.inputFieldBorderRadius
        : AppTokens.homeHeaderSearchFieldBorderRadius;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: br,
        boxShadow: flat ? null : c.cardShadowWithDepth,
      ),
      child: ClipRRect(
        borderRadius: br,
        child: Container(
          height: ChallengeSearchOvalField.height,
          width: double.infinity,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: fillColor ?? c.surface,
            borderRadius: br,
          ),
          child: Row(
            children: [
              Padding(
                padding: EdgeInsets.only(left: 10.w(context)),
                child: AppSvgIcon(
                  path: AppIcons.search,
                  size: 18,
                  color: c.iconPrimary,
                ),
              ),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  onChanged: onChanged,
                  scrollPadding: EdgeInsets.zero,
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 16.sp(context),
                    fontWeight: FontWeight.w600,
                    color: c.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 16.sp(context),
                      fontWeight: FontWeight.w600,
                      color: c.textHint,
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: Colors.transparent,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
        ),
      ),
    );
  }
}

/// Кнопка закрытия в той же строке, с той же тенью что и овал поиска.
/// При [useCheckIcon] — иконка галочки (Tick Square), иначе крестик.
/// [rectangular] — как у [ChallengeSearchOvalField.rectangular] (пикер судей).
class ChallengeSearchBarCloseButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool useCheckIcon;

  /// null → [AppColors.surface]
  final Color? fillColor;

  /// Без тени (как у плоской кнопки в пикере судей).
  final bool flat;

  /// Скругление как у прямоугольного поля поиска (пикер судей).
  final bool rectangular;

  static const double size = ChallengeSearchOvalField.height;

  const ChallengeSearchBarCloseButton({
    super.key,
    required this.onTap,
    this.useCheckIcon = false,
    this.fillColor,
    this.flat = false,
    this.rectangular = false,
  });

  @override
  State<ChallengeSearchBarCloseButton> createState() =>
      _ChallengeSearchBarCloseButtonState();
}

class _ChallengeSearchBarCloseButtonState extends State<ChallengeSearchBarCloseButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _tapController;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _tapController = AnimationController(
      vsync: this,
      duration: BouncyTapStyle.duration,
    );
    _tapController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        _tapController.reset();
        if (mounted) widget.onTap();
      }
    });
    _scale = BouncyTapStyle.scaleAnimation(_tapController);
  }

  @override
  void dispose() {
    _tapController.dispose();
    super.dispose();
  }

  void _onTap() => _tapController.forward();

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    const sz = ChallengeSearchBarCloseButton.size;
    const iconPx = 20.0;
    final corner = widget.rectangular
        ? AppTokens.inputFieldRadius
        : AppTokens.homeHeaderSearchFieldRadius;

    return SizedBox(
      height: sz,
      width: sz,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(corner),
          boxShadow: widget.flat ? null : c.cardShadowWithDepth,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(corner),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _onTap,
            child: ScaleTransition(
              scale: _scale,
              alignment: Alignment.center,
              child: AnimatedBuilder(
                animation: _scale,
                builder: (context, _) {
                  final pressed = _scale.value < 1.0;
                  final check = widget.useCheckIcon;
                  final path = check
                      ? (pressed
                          ? AppIcons.tickSquare
                          : AppIcons.tickSquareLight)
                      : (pressed
                          ? AppIcons.closeSquare
                          : AppIcons.closeSquareLight);
                  final iconColor =
                      check ? c.primary : c.textHint;
                  return Container(
                    height: sz,
                    width: sz,
                    decoration: BoxDecoration(
                      color: widget.fillColor ?? c.surface,
                      borderRadius: BorderRadius.circular(corner),
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        path,
                        width: iconPx,
                        height: iconPx,
                        colorFilter: ColorFilter.mode(
                          iconColor,
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
