import 'package:flutter/material.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/theme/app_icons.dart';
import 'package:brian_app/widgets/common_top_bar.dart';
import 'package:brian_app/widgets/circle_button.dart';
import 'package:brian_app/screens/background_helper.dart';
import 'package:brian_app/widgets/animations.dart';
import 'package:brian_app/utils/responsive.dart';
import 'package:brian_app/data/users_data.dart';
import 'package:brian_app/utils/aura_currency.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/services/haptic_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height,
      decoration: AppBackground.mainGradientThemed(context),
      child: SafeArea(
        child: Column(
          children: [
            BrianTopBar(
              leftWidget: CircleButton(
                svgPath: AppIcons.arrowLeftLight,
                onTap: (_) => Navigator.of(context).pop(),
              ),
            ),
            Expanded(
              child: AnimatedMainBlock(
                margin: EdgeInsets.only(bottom: 98.h(context)),
                padding: EdgeInsets.all(24.w(context)),
                child: const WalletScreenPopupContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WalletScreenPopupContent extends StatefulWidget {
  const WalletScreenPopupContent({super.key});

  @override
  State<WalletScreenPopupContent> createState() =>
      _WalletScreenPopupContentState();
}

class _WalletScreenPopupContentState extends State<WalletScreenPopupContent> {
  int _selectedPackIndex = 1;

  void _onTopUp() {
    HapticService.instance.selectionClick();
    // TODO: in-app purchase (store integration).
  }

  @override
  Widget build(BuildContext context) {
    final bottomSafe = MediaQuery.paddingOf(context).bottom;
    final edgePad = EdgeInsets.all(24.w(context));
    final footerGap = 8.h(context);
    final buttonHeight = 56.h(context);
    final footerHeight = buttonHeight + footerGap + bottomSafe;
    const minContentSlot = 80.0;

    final shopBody = _WalletShopBody(
      selectedPackIndex: _selectedPackIndex,
      onPackSelected: (index) {
        HapticService.instance.selectionClick();
        setState(() => _selectedPackIndex = index);
      },
    );
    final topUpButton = _WalletTopUpButton(onTap: _onTopUp);

    return Padding(
      padding: edgePad,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          final usePinnedFooter =
              height.isFinite && height >= footerHeight + minContentSlot;

          if (!usePinnedFooter) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  shopBody,
                  SizedBox(height: footerGap),
                  topUpButton,
                  if (bottomSafe > 0) SizedBox(height: bottomSafe),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: EdgeInsets.only(bottom: 12.h(context)),
                  child: shopBody,
                ),
              ),
              SizedBox(height: footerGap),
              topUpButton,
              if (bottomSafe > 0) SizedBox(height: bottomSafe),
            ],
          );
        },
      ),
    );
  }
}

class _WalletShopBody extends StatelessWidget {
  const _WalletShopBody({
    required this.selectedPackIndex,
    required this.onPackSelected,
  });

  final int selectedPackIndex;
  final ValueChanged<int> onPackSelected;

  static const _packIllustrations = [
    'assets/images/shop/aura_pack_100.png',
    'assets/images/shop/aura_pack_500.png',
    'assets/images/shop/aura_pack_1000.png',
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final totalAura = UsersData.auraBalance;
    final packTitles = [
      l10n.timePackSmallTitle,
      l10n.timePackMediumTitle,
      l10n.timePackLargeTitle,
    ];
    final packPrices = [
      l10n.timePackSmallPrice,
      l10n.timePackMediumPrice,
      l10n.timePackLargePrice,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: 12.h(context)),
        _AuraHeroBlock(
          auraStr: totalAura.toString(),
          label: l10n.timeBankHeroHoursLabel,
        ),
        SizedBox(height: 20.h(context)),
        Text(
          l10n.timeBankSubtitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Moscow Sans',
            fontSize: 14.sp(context),
            fontWeight: FontWeight.w500,
            height: 1.35,
            color: context.colors.textSecondary,
          ),
        ),
        SizedBox(height: 36.h(context)),
        Row(
          children: [
            for (var i = 0; i < 3; i++) ...[
              if (i > 0) SizedBox(width: 10.w(context)),
              Expanded(
                child: _AuraPackCard(
                  illustrationAsset: _packIllustrations[i],
                  title: packTitles[i],
                  price: packPrices[i],
                  selected: selectedPackIndex == i,
                  onTap: () => onPackSelected(i),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _WalletTopUpButton extends StatelessWidget {
  const _WalletTopUpButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final l10n = AppLocalizations.of(context);

    return SizedBox(
      width: double.infinity,
      height: 56.h(context),
      child: BouncyInkWell(
        materialColor: AppTokens.ovalPrimaryButtonFill(c.primary, true),
        borderRadius: AppTokens.buttonBorderRadius,
        splashEnabled: true,
        onTap: onTap,
        child: Center(
          child: Text(
            l10n.walletTopUp,
            style: TextStyle(
              fontFamily: 'Moscow Sans',
              fontSize: 18.sp(context),
              fontWeight: FontWeight.w700,
              color: c.onPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

class _AuraHeroBlock extends StatelessWidget {
  const _AuraHeroBlock({
    required this.auraStr,
    required this.label,
  });

  final String auraStr;
  final String label;

  static List<Shadow> _primaryGlowShadows(AppColors c) => [
        Shadow(
          color: c.primary.withValues(alpha: 0.38),
          blurRadius: 18,
        ),
        Shadow(
          color: c.primary.withValues(alpha: 0.62),
          blurRadius: 6,
          offset: const Offset(0, 1),
        ),
      ];

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final heroHeight = 280.h(context);
    final auraImageSize = 300.w(context);
    final textShadows = _primaryGlowShadows(c);

    return SizedBox(
      height: heroHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: heroHeight * 0.01,
            left: 0,
            right: 0,
            child: Center(
              child: Image.asset(
                'assets/images/shop/aura_hero_glow.png',
                width: auraImageSize,
                height: auraImageSize,
                fit: BoxFit.contain,
              ),
            ),
          ),
          Positioned(
            top: heroHeight * 0.5,
            left: 0,
            right: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  auraStr,
                  style: AuraCurrency.heroDigitStyle(
                    context: context,
                    color: c.background,
                    fontSize: 64.sp(context),
                  ).copyWith(shadows: textShadows),
                ),
                SizedBox(height: 8.h(context)),
                _HeroUnitLabel(
                  text: label,
                  shadows: textShadows,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroUnitLabel extends StatelessWidget {
  const _HeroUnitLabel({
    required this.text,
    required this.shadows,
  });

  final String text;
  final List<Shadow> shadows;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Text(
      text,
      style: TextStyle(
        fontFamily: 'Moscow Sans',
        fontSize: 11.sp(context),
        fontWeight: FontWeight.w600,
        letterSpacing: 1.4,
        color: c.background,
        shadows: shadows,
      ),
    );
  }
}

class _AuraPackCard extends StatelessWidget {
  const _AuraPackCard({
    required this.illustrationAsset,
    required this.title,
    required this.price,
    required this.selected,
    required this.onTap,
  });

  final String illustrationAsset;
  final String title;
  final String price;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return BouncyInkWell(
      borderRadius: AppTokens.inputFieldBorderRadius,
      materialColor: selected
          ? AppTokens.ovalPrimaryButtonFill(c.primary, true)
          : c.fillSubtle,
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.fromLTRB(
          8.w(context),
          10.h(context),
          8.w(context),
          12.h(context),
        ),
        decoration: BoxDecoration(
          borderRadius: AppTokens.inputFieldBorderRadius,
          border: Border.all(
            color: selected
                ? c.primary.withValues(alpha: 0.45)
                : c.cardStyleBorder.top.color,
          ),
          boxShadow: selected ? c.cardShadowWithDepth : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: Image.asset(
                illustrationAsset,
                fit: BoxFit.contain,
              ),
            ),
            SizedBox(height: 8.h(context)),
            Text(
              title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 13.sp(context),
                fontWeight: FontWeight.w800,
                color: selected ? c.onPrimary : c.textPrimary,
                height: 1.2,
              ),
            ),
            SizedBox(height: 4.h(context)),
            Text(
              price,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Moscow Sans',
                fontSize: 12.sp(context),
                fontWeight: FontWeight.w600,
                color: selected
                    ? c.onPrimary.withValues(alpha: 0.92)
                    : c.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
