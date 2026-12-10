/// How trustworthy / reviewed a piece of sign content is.
enum ContentProvenance {
  /// Verified against an authoritative published source.
  authoritative,

  /// Handshape descriptions authored for Sign Saya; pending native
  /// Deaf signer review.
  authorCaptured,

  /// Calibrated by learners rather than verified sources.
  learnerCalibrated,

  /// Prototype placeholder; not verified content.
  prototype,
}

/// Provenance metadata attached to a sign entry.
class Provenance {
  const Provenance({required this.kind, this.source, this.region, this.note});

  /// Classification of the content's provenance.
  final ContentProvenance kind;

  /// Optional published source the content was verified against.
  final String? source;

  /// Optional region/variant the content applies to.
  final String? region;

  /// Optional free-text note, e.g. review status.
  final String? note;
}
