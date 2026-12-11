import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:brian_app/app_auth.dart';
import 'package:brian_app/screens/main_navigation.dart';
import 'package:brian_app/screens/onboarding_screen.dart';
import 'package:brian_app/theme/app_colors.dart';

/// Picks welcome, post-login onboarding, or main shell from auth + local prefs.
class HomeResolver extends StatefulWidget {
  const HomeResolver({super.key, required this.user});

  final User? user;

  @override
  State<HomeResolver> createState() => _HomeResolverState();
}

class _HomeResolverState extends State<HomeResolver> {
  bool? _postLoginDone;
  late final VoidCallback _postLoginListener;

  @override
  void initState() {
    super.initState();
    _postLoginListener = _reloadPostLoginFlag;
    AppSession.postLoginRevision.addListener(_postLoginListener);
    _reloadPostLoginFlag();
  }

  @override
  void didUpdateWidget(covariant HomeResolver oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user?.uid != widget.user?.uid) {
      _reloadPostLoginFlag();
    }
  }

  @override
  void dispose() {
    AppSession.postLoginRevision.removeListener(_postLoginListener);
    super.dispose();
  }

  Future<void> _reloadPostLoginFlag() async {
    final u = widget.user;
    if (u == null) {
      if (mounted) {
        setState(() => _postLoginDone = null);
      }
      return;
    }
    final done = await AppAuthPrefs.isPostLoginOnboardingDone(u.uid);
    if (!mounted) return;
    setState(() => _postLoginDone = done);
  }

  PostLoginProfileSeed _profileSeed(User user) {
    final dn = user.displayName?.trim();
    final photo = user.photoURL?.trim();
    final email = user.email?.trim();
    return PostLoginProfileSeed(
      displayName: (dn == null || dn.isEmpty) ? null : dn,
      avatarUrl: (photo == null || photo.isEmpty) ? null : photo,
      email: (email == null || email.isEmpty) ? null : email,
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    if (user == null) {
      return const OnboardingScreen();
    }
    if (_postLoginDone == null) {
      final c = context.colors;
      final dimAlpha = Theme.of(context).brightness == Brightness.dark
          ? 0.52
          : 0.38;
      return Stack(
        fit: StackFit.expand,
        children: [
          PostLoginOnboardingScreen(seed: _profileSeed(user)),
          Positioned.fill(
            child: ColoredBox(
              color: Colors.black.withValues(alpha: dimAlpha),
              child: Center(
                child: SizedBox(
                  width: 28,
                  height: 28,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: c.primary,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (!_postLoginDone!) {
      return PostLoginOnboardingScreen(seed: _profileSeed(user));
    }
    return const MainNavigation();
  }
}
