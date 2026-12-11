import 'dart:async';

import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:brian_app/widgets/emoji_glyph.dart';
import 'package:emoji_picker_flutter/locales/default_emoji_set_locale.dart';
import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/widgets/challenge_search_oval_field.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/utils/responsive.dart';

/// Нижний лист: строка поиска как при выборе друга на create challenge, сетка эмодзи.
/// Лист закрывается только кнопкой закрытия; [onEmojiSelected] вызывается при каждом нажатии на эмодзи.
Future<void> showEmojiIconPickerSheet(
  BuildContext context, {
  required ValueChanged<String> onEmojiSelected,
}) {
  final c = context.colors;
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: c.background,
    isScrollControlled: true,
    enableDrag: false,
    sheetAnimationStyle: AnimationStyle(
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 220),
      curve: Curves.easeOutQuart,
      reverseCurve: Curves.easeInCubic,
    ),
    barrierColor: Colors.transparent,
    // Иначе двойной нижний inset с клавиатурой — строка поиска «уезжает».
    useSafeArea: false,
    shape: RoundedRectangleBorder(
      borderRadius: AppTokens.popupBorderRadius,
    ),
    builder: (ctx) => _EmojiIconPickerBody(onEmojiSelected: onEmojiSelected),
  );
}

class _EmojiIconPickerBody extends StatefulWidget {
  final ValueChanged<String> onEmojiSelected;

  const _EmojiIconPickerBody({required this.onEmojiSelected});

  @override
  State<_EmojiIconPickerBody> createState() => _EmojiIconPickerBodyState();
}

class _EmojiIconPickerBodyState extends State<_EmojiIconPickerBody> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  final _utils = EmojiPickerUtils();
  Timer? _searchDebounce;

  List<CategoryEmoji> _categories = [];
  List<Emoji> _all = [];
  List<Emoji> _visible = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadEmojis();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    final q = text.trim();
    if (q.isEmpty) {
      setState(() => _visible = List<Emoji>.from(_all));
      return;
    }
    _searchDebounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      _runSearch(q);
    });
  }

  Future<void> _loadEmojis() async {
    final locale = Localizations.localeOf(context);
    final raw = getDefaultEmojiLocale(locale);
    final filtered = await _utils.filterUnsupported(raw);
    if (!mounted) return;
    final all = <Emoji>[];
    for (final cat in filtered) {
      all.addAll(cat.emoji);
    }
    setState(() {
      _categories = filtered;
      _all = all;
      _visible = all;
      _loading = false;
    });
  }

  Future<void> _runSearch(String query) async {
    final found = await _utils.searchEmoji(query, _categories);
    if (!mounted) return;
    setState(() => _visible = found);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final screenH = MediaQuery.sizeOf(context).height;
    final preferredH = screenH * 0.75;

    return SafeArea(
      top: true,
      bottom: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxH = constraints.maxHeight;
          final h = maxH.isFinite && maxH < preferredH ? maxH : preferredH;

          final searchPadTop = 10.h(context);
          final searchPadBottom = 10.h(context);
          final fadeH = 20.h(context);
          final gridTopPad =
              searchPadTop + ChallengeSearchOvalField.height + searchPadBottom;
          // Градиент от верхней границы листа вниз (ниже поиска — затухание в сетку).
          final gradientOverlayHeight = gridTopPad + fadeH;

          Widget scrollUnderlay() {
            if (_loading) {
              return Padding(
                padding: EdgeInsets.only(top: gridTopPad),
                child: Center(
                  child: CircularProgressIndicator(
                    color: c.primary,
                    strokeWidth: 2,
                  ),
                ),
              );
            }
            if (_visible.isEmpty) {
              return Padding(
                padding: EdgeInsets.only(top: gridTopPad),
                child: Center(
                  child: Text(
                    'No matches',
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 15.sp(context),
                      color: c.textSecondary,
                    ),
                  ),
                ),
              );
            }
            return RepaintBoundary(
              child: GridView.custom(
                physics: const ClampingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                cacheExtent: 500,
                padding: EdgeInsets.fromLTRB(
                  24.w(context),
                  gridTopPad,
                  24.w(context),
                  16.h(context),
                ),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                  mainAxisSpacing: 4.h(context),
                  crossAxisSpacing: 4.w(context),
                  childAspectRatio: 1,
                ),
                childrenDelegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final emoji = _visible[index];
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => widget.onEmojiSelected(emoji.emoji),
                      child: Center(
                        child: EmojiGlyph(emoji.emoji, fontSize: 26),
                      ),
                    );
                  },
                  childCount: _visible.length,
                  addRepaintBoundaries: false,
                  addAutomaticKeepAlives: false,
                ),
              ),
            );
          }

          return SizedBox(
            width: double.infinity,
            height: h,
            child: ClipRRect(
              child: Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  Positioned.fill(child: scrollUnderlay()),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: gradientOverlayHeight,
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              c.background,
                              c.background.withValues(alpha: 0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        24.w(context),
                        searchPadTop,
                        24.w(context),
                        searchPadBottom,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: ChallengeSearchOvalField(
                              controller: _searchController,
                              focusNode: _searchFocusNode,
                              onChanged: _onSearchChanged,
                              hintText: AppLocalizations.of(context).searchHint,
                              rectangular: true,
                            ),
                          ),
                          SizedBox(width: 8.w(context)),
                          ChallengeSearchBarCloseButton(
                            onTap: () {
                              _searchController.clear();
                              Navigator.of(context).pop();
                            },
                            rectangular: true,
                          ),
                        ],
                      ),
                    ),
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
