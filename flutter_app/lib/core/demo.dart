import 'package:flutter/material.dart';

/// A demo build can be driven from the page URL, so a client demo or a
/// screenshot run can open straight onto a signed-in screen.
///
/// It only exists when the build is compiled with:
///   flutter build web --dart-define=DEMO_MODE=true
/// and even then it only reacts to explicit query parameters:
///   ?demo=owner@nilegrand.test&lang=ar&tab=0
///   ?demo=customer@demo.test&lang=ar&screen=hall&hall=<hallId>
///
/// A normal build has DEMO_MODE false, never reads the URL, and the path is
/// dead code. Do not pass the define for anything a client will see.
class DemoLaunch {
  const DemoLaunch({
    required this.email,
    this.password = 'Password123!',
    this.locale,
    this.tab = 0,
    this.screen,
    this.hallId,
    this.intro,
  });

  final String email;
  final String password;
  final Locale? locale;
  final int tab;
  final String? screen;
  final String? hallId;

  /// Pins the animated intro to one frame (0..1) instead of playing it, so the
  /// intro can be photographed. Demo builds only.
  final double? intro;

  static const bool enabled = bool.fromEnvironment('DEMO_MODE');

  static DemoLaunch? fromUrl() {
    if (!enabled) return null;
    final query = Uri.base.queryParameters;
    final email = query['demo'];
    if (email == null || email.isEmpty) return null;
    final lang = query['lang'];
    return DemoLaunch(
      email: email,
      password: query['password'] ?? 'Password123!',
      locale: lang == 'ar' ? const Locale('ar') : (lang == 'en' ? const Locale('en') : null),
      tab: int.tryParse(query['tab'] ?? '') ?? 0,
      screen: query['screen'],
      hallId: query['hall'],
      intro: double.tryParse(query['intro'] ?? ''),
    );
  }
}
