/// A sign language supported by a [SignPack].
///
/// Positional arguments are `code`, `displayName`, and `locale`.
/// [prefix] is the lowercase language-scoped id prefix (`asl` / `fsl`)
/// derived from [code].
enum SignLanguage {
  asl('ASL', 'American Sign Language', 'en'),
  fsl('FSL', 'Filipino Sign Language', 'en');

  const SignLanguage(this.code, this.displayName, this.locale);

  /// Uppercase language code, e.g. `ASL`.
  final String code;

  /// Human-readable language name, e.g. `American Sign Language`.
  final String displayName;

  /// Locale tag for accompanying copy, e.g. `en`.
  final String locale;

  /// Lowercase id prefix for signs in this language, e.g. `asl`.
  String get prefix => code.toLowerCase();
}
