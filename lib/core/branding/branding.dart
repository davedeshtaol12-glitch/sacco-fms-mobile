import 'package:flutter/material.dart';

/// Institution branding from the SACCO's approved installation file. All fields are the
/// SACCO's own; the app ships no provider branding.
class Branding {
  Branding({
    required this.name,
    required this.shortName,
    required this.primary,
    required this.secondary,
    this.logoAsset,
    this.supportPhone,
    this.supportEmail,
  });

  final String name;
  final String shortName;
  final Color primary;
  final Color secondary;
  final String? logoAsset;
  final String? supportPhone;
  final String? supportEmail;

  static Color? _hex(Object? v) {
    if (v is! String) return null;
    final m = RegExp(r'^#([0-9a-fA-F]{6})$').firstMatch(v.trim());
    return m == null ? null : Color(0xFF000000 | int.parse(m.group(1)!, radix: 16));
  }

  factory Branding.fromJson(Map<String, dynamic> j) {
    final name = (j['name'] as String?)?.trim() ?? '';
    final shortName = (j['shortName'] as String?)?.trim() ?? '';
    final primary = _hex(j['primaryColor']);
    final secondary = _hex(j['secondaryColor']);
    if (name.isEmpty || name.length > 80) throw FormatException('branding.name is required (maximum 80 characters)');
    if (shortName.isEmpty || shortName.length > 12) throw FormatException('branding.shortName is required (maximum 12 characters)');
    if (primary == null || secondary == null) throw FormatException('branding colors must be #RRGGBB');
    final logo = (j['logoAsset'] as String?)?.trim();
    return Branding(
      name: name,
      shortName: shortName,
      primary: primary,
      secondary: secondary,
      logoAsset: logo == null || logo.isEmpty ? null : logo,
      supportPhone: (j['supportPhone'] as String?)?.trim(),
      supportEmail: (j['supportEmail'] as String?)?.trim(),
    );
  }

  /// Initials for the monogram used when the SACCO supplies no logo.
  String get monogram => shortName.length <= 3 ? shortName.toUpperCase() : shortName.substring(0, 3).toUpperCase();
}
