import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../branding/branding.dart';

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
class AppConfig {
  AppConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.tenantCode,
    required this.branding,
  });

  final AppEnvironment environment;
  final Uri apiBaseUrl;
  final String tenantCode;
  final Branding branding;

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
    final tenant = (json['tenantCode'] as String?)?.trim() ?? '';
    if (!RegExp(r'^[A-Za-z0-9_-]{2,40}$').hasMatch(tenant)) throw ConfigException('tenantCode is missing or not valid');
    final b = json['branding'];
    if (b is! Map<String, dynamic>) throw ConfigException('branding is required');
    return AppConfig(environment: env, apiBaseUrl: uri, tenantCode: tenant, branding: Branding.fromJson(b));
  }

  /// Loads the installation file assets/config/NAME.json. The installation is chosen at build time with
  /// `--dart-define=SACCO_INSTALLATION=name`; the default is the development installation.
  static Future<AppConfig> load({String installation = const String.fromEnvironment('SACCO_INSTALLATION', defaultValue: 'development')}) async {
    if (!RegExp(r'^[A-Za-z0-9_-]{1,60}$').hasMatch(installation)) throw ConfigException('installation name is not valid');
    final text = await rootBundle.loadString('assets/config/$installation.json');
    return AppConfig.fromJson(jsonDecode(text) as Map<String, dynamic>);
  }
}
