import 'package:flutter/material.dart';
import 'package:brian_app/l10n/app_localizations.dart';
import 'package:brian_app/locale/locale_controller.dart';
import 'package:brian_app/locale/supported_app_locales.dart';
import 'package:brian_app/main.dart' show localeController;
import 'package:brian_app/services/haptic_service.dart';
import 'package:brian_app/theme/app_colors.dart';
import 'package:brian_app/theme/app_tokens.dart';
import 'package:brian_app/utils/responsive.dart';

Future<void> showAppLanguagePicker(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final platform = WidgetsBinding.instance.platformDispatcher.locale;
  final resolved = LocaleController.resolvedForDisplay(platform);

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    showDragHandle: false,
    builder: (ctx) {
      final c = ctx.colors;
      return SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: AppTokens.popupBorderRadius,
            border: c.cardStyleBorder,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  16.w(ctx), 10.h(ctx), 16.w(ctx), 16.h(ctx)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: EdgeInsets.only(bottom: 14.h(ctx)),
                      decoration: BoxDecoration(
                        color: c.textHint.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  Text(
                    l10n.languageSheetTitle,
                    style: TextStyle(
                      fontFamily: 'Moscow Sans',
                      fontSize: 18.sp(ctx),
                      fontWeight: FontWeight.w700,
                      color: c.textPrimary,
                    ),
                  ),
                  SizedBox(height: 12.h(ctx)),
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: EdgeInsets.zero,
                    leading: Text(
                      AppLanguageOption.forLocale(resolved)?.flagEmoji ?? '🌐',
                      style: const TextStyle(fontSize: 26),
                    ),
                    title: Text(
                      l10n.languageOptionSystem,
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        fontWeight: FontWeight.w600,
                        color: c.textPrimary,
                      ),
                    ),
                    subtitle: Text(
                      AppLanguageOption.forLocale(resolved)?.nativeName ??
                          'English',
                      style: TextStyle(
                        fontFamily: 'Moscow Sans',
                        fontSize: 13.sp(ctx),
                        color: c.textSecondary,
                      ),
                    ),
                    trailing: localeController.localeOverride == null
                        ? Icon(Icons.check_rounded, color: c.primary)
                        : null,
                    onTap: () async {
                      HapticService.instance.selectionClick();
                      await localeController.setLocaleOverride(null);
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                  ),
                  Divider(height: 24.h(ctx), color: c.borderSubtle),
                  ...AppLanguageOption.all.map((opt) {
                    final selected = localeController.localeOverride != null &&
                        localeController.localeOverride!.languageCode ==
                            opt.locale.languageCode;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: EdgeInsets.zero,
                      leading: Text(
                        opt.flagEmoji,
                        style: const TextStyle(fontSize: 26),
                      ),
                      title: Text(
                        opt.nativeName,
                        style: TextStyle(
                          fontFamily: 'Moscow Sans',
                          fontWeight: FontWeight.w500,
                          color: c.textPrimary,
                        ),
                      ),
                      trailing: selected
                          ? Icon(Icons.check_rounded, color: c.primary)
                          : null,
                      onTap: () async {
                        HapticService.instance.selectionClick();
                        await localeController.setLocaleOverride(opt.locale);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                      },
                    );
                  }),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
