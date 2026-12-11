import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/utils/responsive.dart';

/// Поле поиска в раскрытой строке [ExpandableSearchRow] (ширина — от родителя).
/// Овал, без обводки; [borderRadius]: null → [AppTokens.homeHeaderSearchFieldBorderRadius].
class FriendsSearchOvalField extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode? focusNode;
  final ValueChanged<String>? onChanged;
  final String hintText;

  /// null → [AppTokens.homeHeaderSearchFieldBorderRadius] (капсула в шапке).
  final BorderRadius? borderRadius;

  const FriendsSearchOvalField({
    super.key,
    required this.controller,
    this.focusNode,
    this.onChanged,
    this.hintText = 'Search...',
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final br = borderRadius ?? AppTokens.homeHeaderSearchFieldBorderRadius;
    return ClipRRect(
      borderRadius: br,
      child: Container(
        height: ExpandableSearchRow.searchOvalHeight,
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: br,
          boxShadow: c.cardShadowWithDepth,
        ),
        child: Center(
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 10),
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
                  style: TextStyle(
                    fontFamily: 'Moscow Sans',
                    fontSize: 16.sp(context),
                    fontWeight: FontWeight.w500,
                    color: c.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: hintText,
                    hintStyle: TextStyle(
                      color: c.textSecondary,
                      fontWeight: FontWeight.w500,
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
            ],
          ),
        ),
      ),
    );
  }
}

/// Одна строка заголовка: слева контент при свёрнутом поиске, справа — поиск и сортировка.
/// При раскрытии поиска: овал (easeInOut, без отрицательной ширины) + кнопка крестик→сортировка.
class ExpandableSearchRow extends StatefulWidget {
  /// Виджеты слева, когда поиск свёрнут (например заголовок + Spacer()).
  final List<Widget> leftWhenCollapsed;

  /// Опционально: виджеты между leftWhenCollapsed и кнопками поиск/сортировка (например календарь на Home).
  final List<Widget>? middleWhenCollapsed;

  /// Нажатие на кнопку сортировки.
  final VoidCallback? sortOnTap;

  /// Подсказка в поле поиска.
  final String hintText;

  /// Вызывается при изменении текста (поиск после 2+ символов обрабатывается на стороне экрана).
  final ValueChanged<String>? onSearchQueryChanged;

  /// Переопределение скругления; по умолчанию овал как [AppTokens.homeHeaderSearchFieldBorderRadius].
  final BorderRadius? searchFieldBorderRadius;

  static const _duration = Duration(milliseconds: 380);
  static const _btnW = 36.0;

  /// Высота овала поиска (как на Friends).
  static const double searchOvalHeight = _btnW;

  const ExpandableSearchRow({
    super.key,
    required this.leftWhenCollapsed,
    this.middleWhenCollapsed,
    this.sortOnTap,
    this.hintText = 'Search...',
    this.onSearchQueryChanged,
    this.searchFieldBorderRadius,
  });

  @override
  State<ExpandableSearchRow> createState() => _ExpandableSearchRowState();
}

class _ExpandableSearchRowState extends State<ExpandableSearchRow>
    with TickerProviderStateMixin {
  bool _expanded = false;
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  AnimationController? _expandController;
  Animation<double>? _expandT;

  @override
  void initState() {
    super.initState();
    _expandController = AnimationController(
      vsync: this,
      duration: ExpandableSearchRow._duration,
    );
    _expandT = CurvedAnimation(
      parent: _expandController!,
      curve: Curves.easeInOut,
      reverseCurve: Curves.easeInOut,
    );
    // Закрытие поиска только по крестику; при потере фокуса (прокрутка списка и т.д.) поиск остаётся открытым.
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    _expandController?.dispose();
    super.dispose();
  }

  void _closeSearch() {
    if (!_expanded) return;
    // Сначала сбрасываем запрос, чтобы списки перерендерились с полными данными
    widget.onSearchQueryChanged?.call('');
    _controller.clear();
    _focusNode.unfocus();
    _expandController?.reverse().then((_) {
      if (mounted) setState(() => _expanded = false);
    });
  }

  void _openSearch() {
    setState(() => _expanded = true);
    _expandController?.reset();
    _expandController?.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusNode.requestFocus();
    });
  }

  Widget _buildOval(BuildContext context, AppColors c) {
    final expandT = _expandT ?? const AlwaysStoppedAnimation<double>(1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW =
            constraints.maxWidth.isFinite ? constraints.maxWidth : 300.0;
        final maxOvalW = maxW.clamp(ExpandableSearchRow._btnW, double.infinity);
        return AnimatedBuilder(
          animation: expandT,
          builder: (context, _) {
            // Defensive: clamp progress to 0..1 so width is never negative (e.g. after hot reload with old curve)
            final progress = expandT.value.clamp(0.0, 1.0);
            final ovalW = (ExpandableSearchRow._btnW +
                    (maxOvalW - ExpandableSearchRow._btnW) * progress)
                .clamp(ExpandableSearchRow._btnW, double.infinity);
            return SizedBox(
              width: ovalW,
              child: FriendsSearchOvalField(
                controller: _controller,
                focusNode: _focusNode,
                onChanged: (value) =>
                    widget.onSearchQueryChanged?.call(value),
                hintText: widget.hintText,
                borderRadius: widget.searchFieldBorderRadius,
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    if (_expanded) {
      return Row(
        children: [
          Expanded(child: _buildOval(context, c)),
          SizedBox(width: 8.w(context)),
          AnimatedBuilder(
            animation: _expandT!,
            builder: (context, _) {
              final p = _expandT!.value;
              return CircleButton(
                svgPath:
                    p > 0.3 ? AppIcons.closeSquareLight : AppIcons.sortLight,
                svgPathPressed: p > 0.3 ? AppIcons.closeSquare : null,
                onTap: (_) => _closeSearch(),
              );
            },
          ),
        ],
      );
    }
    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              ...widget.leftWhenCollapsed,
              ...?widget.middleWhenCollapsed,
            ],
          ),
        ),
        CircleButton(
          svgPath: AppIcons.search,
          onTap: (_) => _openSearch(),
        ),
        SizedBox(width: 8.w(context)),
        CircleButton(
          svgPath: AppIcons.sortLight,
          onTap: (_) => widget.sortOnTap?.call(),
        ),
      ],
    );
  }
}
