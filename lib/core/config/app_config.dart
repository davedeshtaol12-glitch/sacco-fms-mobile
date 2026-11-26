import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../branding/branding.dart';
import '../format/date_format.dart';

enum AppEnvironment { development, staging, production }

class ConfigException implements Exception {
  ConfigException(this.message);
  final String message;
  @override
  String toString() => 'ConfigException: $message';
}

/// One installation of the app: which SACCO's own API it talks to and how it looks. Every
/// SACCO supplies its own file (see assets/config/installation.example.json); nothing here
/// points at a company server, and no provider branding is built in.
/// The modules a SACCO shows its members in this installation. A module that is switched off has no
/// tab, no entry point and no calls; the API enforces its own switches independently.
class Features {
  const Features({this.savings = true, this.loans = true, this.shares = true, this.notifications = true, this.profileUpdates = true, this.transfers = false});
  final bool savings, loans, shares, notifications, profileUpdates;

  /// Own-account transfers from the app. **Off unless an installation file says `"transfers": true`** (isolated test installations); a production installation leaves it out. The SACCO's API enforces its own gate
  /// (installation switch, SACCO setting, verified device key) whatever this says; this only decides whether the app offers the screens.
  final bool transfers;
  factory Features.fromJson(Object? j) {
    if (j == null) return const Features();
    if (j is! Map<String, dynamic>) throw ConfigException('features must be an object');
    bool b(String k) {
      final v = j[k];
      if (v == null) return true;
      if (v is! bool) throw ConfigException('features.$k must be true or false');
      return v;
    }
    return Features(savings: b('savings'), loans: b('loans'), shares: b('shares'), notifications: b('notifications'), profileUpdates: b('profileUpdates'), transfers: j['transfers'] == true);
  }
}

/// Local security of the app on the phone. After this many seconds without a touch (or in the background)
/// the app locks and needs the phone's own unlock; with `localUnlock` false the period ends the session instead.
/// This never authorises a transaction: the SACCO still requires the device-key signature and the credential.
class SecurityConfig {
  const SecurityConfig({this.inactivityLockSeconds = 120, this.localUnlock = true});
  final int inactivityLockSeconds;
  final bool localUnlock;
  factory SecurityConfig.fromJson(Object? j) {
    if (j == null) return const SecurityConfig();
    if (j is! Map<String, dynamic>) throw ConfigException('security must be an object');
    final s = j['inactivityLockSeconds'] ?? 120;
    if (s is! int || s < 30 || s > 3600) throw ConfigException('security.inactivityLockSeconds must be a whole number from 30 to 3600');
    final u = j['localUnlock'] ?? true;
    if (u is! bool) throw ConfigException('security.localUnlock must be true or false');
    return SecurityConfig(inactivityLockSeconds: s, localUnlock: u);
  }
}

class AppConfig {
  AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.tenantCode,
    required this.branding,
    this.features = const Features(),
    this.security = const SecurityConfig(),
    this.calendar = CalendarSystem.gregorian,
    this.defaultLocale = 'en',
  });

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final String tenantCode;
  final Branding branding;
  final Features features;
  final SecurityConfig security;
  final CalendarSystem calendar;

  /// The language used when the phone's language is not one the app has (today: en).
  final String defaultLocale;

  bool get isDevelopment => environment == AppEnvironment.development;

  /// Hosts that may be reached without TLS, and only in a development installation: the
  /// machine itself and the Android emulator's alias for it.
  static const Set<String> developmentCleartextHosts = {'localhost', '127.0.0.1', '10.0.2.2'};

  /// Validates and builds a configuration. `releaseMode` is injectable for tests; the app
  /// passes [kReleaseMode]. Rules: staging and production need https; a development
  /// installation may use http only for loopback hosts; a release build refuses a development
  /// installation altogether, so the development outbox of one-time codes can never meet real members.
  factory AppConfig.fromJson(Map<String, dynamic> json, {bool releaseMode = kReleaseMode}) {
    final envName = (json['environment'] as String?)?.trim().toLowerCase();
    final env = AppEnvironment.values.where((e) => e.name == envName).firstOrNull;
    if (env == null) throw ConfigException('environment must be development, staging or production');
    if (releaseMode && env == AppEnvironment.development) {
      throw ConfigException('A release build cannot use a development installation');
    }
    final raw = (json['apiBaseUrl'] as String?)?.trim() ?? '';
    final uri = Uri.tryParse(raw);
    if (uri == null || !uri.hasAuthority || uri.host.isEmpty) throw ConfigException('apiBaseUrl is not a valid URL');
    if (uri.hasQuery || uri.hasFragment || uri.userInfo.isNotEmpty) {
      throw ConfigException('apiBaseUrl must not contain credentials, a query or a fragment');
    }
    if (uri.scheme == 'http') {
      if (env != AppEnvironment.development || !developmentCleartextHosts.contains(uri.host)) {
        throw ConfigException('apiBaseUrl must use https (plain http is allowed only for localhost in development)');
      }
    } else if (uri.scheme != 'https') {
      throw ConfigException('apiBaseUrl must use https');
    }
    // Member transfers are not released for production installations in this version: the module cannot be switched on in a production installation file, whatever the server allows.
    if (env == AppEnvironment.production && Features.fromJson(json['features']).transfers) {
      throw ConfigException('features.transfers must not be set in a production installation (member transfers are not released)');
    }
    // The shipped example file is a template, not an installation: a release build refuses its placeholder values.
    if (releaseMode && (uri.host.endsWith('.example') || (json['tenantCode'] as String?)?.trim() == 'YOURSACCO')) {
      throw ConfigException('The installation file still holds the example placeholders (apiBaseUrl / tenantCode)');
    }
    final tenant = (json['tenantCode'] as String?)?.trim() ?? '';
    if (!RegExp(r'^[A-Za-z0-9_-]{2,40}$').hasMatch(tenant)) throw ConfigException('tenantCode is missing or not valid');
    final b = json['branding'];
    if (b is! Map<String, dynamic>) throw ConfigException('branding is required');
    final cal = (json['calendar'] as String?)?.trim().toLowerCase() ?? 'gregorian';
    if (cal != 'gregorian' && cal != 'ethiopian') throw ConfigException('calendar must be gregorian or ethiopian');
    final loc = (json['defaultLocale'] as String?)?.trim() ?? 'en';
    if (!RegExp(r'^[a-z]{2,3}$').hasMatch(loc)) throw ConfigException('defaultLocale is not valid');
    return AppConfig(
      environment: env,
      apiBaseUrl: uri,
      tenantCode: tenant,
      branding: Branding.fromJson(b),
      features: Features.fromJson(json['features']),
      security: SecurityConfig.fromJson(json['security']),
      calendar: cal == 'ethiopian' ? CalendarSystem.ethiopian : CalendarSystem.gregorian,
      defaultLocale: loc,
    );
  }

  /// Loads the installation file assets/config/NAME.json. The installation is chosen at build time with
  /// `--dart-define=SACCO_INSTALLATION=name`; the default is the development installation.
  static Future<AppConfig> load({String installation = const String.fromEnvironment('SACCO_INSTALLATION', defaultValue: 'development')}) async {
    if (!RegExp(r'^[A-Za-z0-9_-]{1,60}$').hasMatch(installation)) throw ConfigException('installation name is not valid');
    final text = await rootBundle.loadString('assets/config/$installation.json');
    return AppConfig.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}
