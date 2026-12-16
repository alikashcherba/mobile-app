import 'package:flutter/material.dart';
import 'package:brian_app/data/challenge_categories.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/widgets/animations.dart';

/// Плитка категории в сетке Home.
class CategoryGridTile extends StatelessWidget {
  const CategoryGridTile({
    super.key,
    required this.def,
    required this.index,
    required this.challengeCountLabel,
    required this.onTap,
  });

  final ChallengeCategoryDef def;
  final int index;
  final String challengeCountLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shadowColor = Color.lerp(
          def.gradientColors.first,
          def.gradientColors.last,
          0.5,
        ) ??
        def.gradientColors.last;
    final radius = AppTokens.borderRadius24;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        return RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: shadowColor.withValues(alpha: c.isDark ? 0.26 : 0.20),
                  blurRadius: 16,
                  spreadRadius: -2,
                  offset: const Offset(0, 7),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: BouncyInkWell(
                onTap: onTap,
                borderRadius: radius,
                child: SizedBox(
                  width: w,
                  height: h,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      ColoredBox(color: def.gradientColors.last),
                      Image.asset(
                        def.illustrationAsset,
                        fit: BoxFit.cover,
                        width: w,
                        height: h,
                        alignment: Alignment.center,
                        errorBuilder: (_, __, ___) => DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: def.gradientColors,
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        left: 18.w(context),
                        top: 18.h(context),
                        right: w * 0.32,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              categoryDisplayTitle(
                                AppLocalizations.of(context),
                                def.id,
                                short: true,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontFamily: 'Moscow Sans',
                                fontSize: 16.sp(context),
                                fontWeight: FontWeight.w800,
                                color: Colors.white,
                                height: 1.1,
                                shadows: const [
                                  Shadow(
                                    color: Color(0x44000000),
                                    blurRadius: 6,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                            SizedBox(height: 6.h(context)),
                            Text(
                              challengeCountLabel,
                              style: TextStyle(
                                fontFamily: 'Moscow Sans',
                                fontSize: 12.sp(context),
                                fontWeight: FontWeight.w600,
                                color: Colors.white.withValues(alpha: 0.92),
                                shadows: const [
                                  Shadow(
                                    color: Color(0x33000000),
                                    blurRadius: 4,
                                    offset: Offset(0, 1),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Полноширинная плитка «Архив» внизу сетки.
class CategoryArchiveGridTile extends StatelessWidget {
  const CategoryArchiveGridTile({
    super.key,
    required this.challengeCountLabel,
    required this.onTap,
  });

  final String challengeCountLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = c.isDark;
    final grayA = dark ? const Color(0xFF52525B) : const Color(0xFFC5CED8);
    final grayB = dark ? const Color(0xFF3F3F46) : const Color(0xFF9AA8B8);
    final radius = AppTokens.borderRadius24;

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final h = constraints.maxHeight;

        return RepaintBoundary(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: radius,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: dark ? 0.22 : 0.10),
                  blurRadius: 14,
                  spreadRadius: -2,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: radius,
              child: BouncyInkWell(
                onTap: onTap,
                borderRadius: radius,
                child: SizedBox(
                  width: w,
                  height: h,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [grayA, grayB],
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: 18.w(context),
                          top: 18.h(context),
                          right: w * 0.32,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                AppLocalizations.of(context).archiveTitle,
                                style: TextStyle(
                                  fontFamily: 'Moscow Sans',
                                  fontSize: 17.sp(context),
                                  fontWeight: FontWeight.w800,
                                  height: 1.15,
                                  color: Colors.white,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0x44000000),
                                      blurRadius: 6,
                                      offset: Offset(0, 1),
                                    ),
                                  ],
                                ),
                              ),
                              SizedBox(height: 6.h(context)),
                              Text(
                                challengeCountLabel,
                                style: TextStyle(
                                  fontFamily: 'Moscow Sans',
                                  fontSize: 12.sp(context),
                                  fontWeight: FontWeight.w600,
                                  height: 1.15,
                                  color: Colors.white.withValues(alpha: 0.95),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Positioned(
                          right: 12.w(context),
                          bottom: 0,
                          child: Image.asset(
                            kArchiveCategoryIllustrationAsset,
                            height: h * 1.08,
                            fit: BoxFit.contain,
                            errorBuilder: (_, __, ___) => AppSvgIcon(
                              path: AppIcons.folderLight,
                              size: h * 0.65,
                              color: Colors.white.withValues(alpha: 0.95),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
