import 'dart:async';
import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';

/// Шапка модалки с ручкой: закрытие только потягиванием за эту область.
class ModalSheetHeader extends StatefulWidget {
  final Widget child;

  const ModalSheetHeader({super.key, required this.child});

  @override
  State<ModalSheetHeader> createState() => _ModalSheetHeaderState();
}

class _ModalSheetHeaderState extends State<ModalSheetHeader> {
  static const double _closeDragThreshold = 80;

  double _dragDelta = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return GestureDetector(
      onVerticalDragUpdate: (details) {
        setState(() => _dragDelta += details.delta.dy);
      },
      onVerticalDragEnd: (details) {
        final close = _dragDelta > _closeDragThreshold ||
            (details.primaryVelocity != null && details.primaryVelocity! > 300);
        _dragDelta = 0;
        if (close && context.mounted) Navigator.of(context).pop();
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: EdgeInsets.only(top: 12.h(context)),
            width: 40.w(context),
            height: 4.h(context),
            decoration: BoxDecoration(
              color: c.textHint,
              borderRadius: BorderRadius.circular(2.w(context)),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              16.w(context),
              16.h(context),
              16.w(context),
              12.h(context),
            ),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}

class ModalUtils {
  static Future<T?> showFullScreenBottomSheet<T>({
    required BuildContext context,
    required String title,
    required Widget child,
    bool isDismissible = true,
    bool enableDrag = false,
  }) {
    final mediaQuery = MediaQuery.of(context);
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
        child: SizedBox(
          height: mediaQuery.size.height,
          child: _SheetHost(
            title: title,
            child: child,
          ),
        ),
      ),
    );
  }
}

class _SheetHost extends StatefulWidget {
  final String title;
  final Widget child;

  const _SheetHost({required this.title, required this.child});

  @override
  State<_SheetHost> createState() => _SheetHostState();
}

class _SheetHostState extends State<_SheetHost> {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: AppTokens.popupBorderRadius,
      ),
      child: Column(
        children: [
          ModalSheetHeader(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 24.sp(context),
                      fontWeight: FontWeight.w800,
                      color: c.textPrimary,
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.of(context).pop(),
                  child: Container(
                    width: 32.w(context),
                    height: 32.h(context),
                    decoration: BoxDecoration(
                      color: c.fillMedium,
                      shape: BoxShape.circle,
                      border: c.cardStyleBorder,
                      boxShadow: c.cardShadowWithDepth,
                    ),
                    child: AppSvgIcon(
                      path: AppIcons.closeSquareLight,
                      size: 18.w(context),
                      color: c.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(
                20.w(context),
                0,
                20.w(context),
                20.h(context),
              ),
              children: [widget.child],
            ),
          ),
        ],
      ),
    );
  }
}
