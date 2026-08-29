/// Generates optimised Cloudinary delivery URLs for different use-cases.
///
/// Original URLs stored in Firestore are **never** modified — this class
/// takes a source URL and returns a new URL with Cloudinary transformation
/// parameters appended.
///
/// Cloudinary URL anatomy:
/// `https://res.cloudinary.com/{cloud}/image/upload/{transformations}/{version}/{path}`
///
/// Transformations are inserted between `upload/` and the version/path.
class CloudinaryOptimizer {
  CloudinaryOptimizer._();

  static const String _cdnBase = 'res.cloudinary.com';

  // ---------------------------------------------------------------------------
  // Preset sizes
  // ---------------------------------------------------------------------------

  /// Feed card thumbnail — small, lightweight, fast to decode.
  /// ~300-360px wide depending on device pixel ratio.
  static const int feedThumbWidth = 360;

  /// Horizontal list card (Bestsellers / New Arrivals) — slightly larger.
  static const int listCardWidth = 400;

  /// Detail page cover — good quality but still not the original.
  static const int detailWidth = 720;

  /// Full-screen / hero image — near-original quality.
  static const int fullResWidth = 1200;

  // ---------------------------------------------------------------------------
  // Public API
  // ---------------------------------------------------------------------------

  /// Optimised thumbnail for the product feed grid.
  /// Uses `f_auto` (WebP/AVIF), `q_auto`, width capped at [feedThumbWidth].
  static String feedThumbnail(String? sourceUrl) =>
      _transform(sourceUrl, feedThumbWidth);

  /// Slightly larger thumbnail for horizontal scroll lists.
  static String listCardImage(String? sourceUrl) =>
      _transform(sourceUrl, listCardWidth);

  /// Detail page image.
  static String detailImage(String? sourceUrl) =>
      _transform(sourceUrl, detailWidth);

  /// High-resolution image (full-screen preview).
  static String fullResolution(String? sourceUrl) =>
      _transform(sourceUrl, fullResWidth);

  /// Returns an optimised URL scaled to [targetWidth] pixels wide.
  static String sized(String? sourceUrl, int targetWidth) =>
      _transform(sourceUrl, targetWidth);

  // ---------------------------------------------------------------------------
  // Internal
  // ---------------------------------------------------------------------------

  /// Core transformation logic.
  ///
  /// For Cloudinary-hosted URLs, inserts `f_auto,q_auto,w_{width}` between
  /// `upload/` and the version/path segment.
  ///
  /// Returns the original URL unchanged if it is not a valid Cloudinary URL
  /// or is empty/null.
  static String _transform(String? sourceUrl, int width) {
    if (sourceUrl == null || sourceUrl.isEmpty) return sourceUrl ?? '';
    if (!sourceUrl.startsWith('https://')) return sourceUrl;
    if (!sourceUrl.contains(_cdnBase)) return sourceUrl;

    // Already has transformations? Skip to avoid double-transforming.
    if (_hasTransformations(sourceUrl)) return sourceUrl;

    // Find the insertion point: right after `upload/`
    const marker = '/upload/';
    final uploadIdx = sourceUrl.indexOf(marker);
    if (uploadIdx == -1) return sourceUrl;

    final before = sourceUrl.substring(0, uploadIdx + marker.length);
    final after = sourceUrl.substring(uploadIdx + marker.length);

    // Build transformation string.
    // f_auto = automatic format (WebP/AVIF where supported)
    // q_auto = automatic quality
    // w_{width} = resize to target width
    // dpr_auto = device-pixel-ratio aware (serves sharper images on retina)
    final transforms = 'f_auto,q_auto,w_$width,dpr_auto';

    return '$before$transforms/$after';
  }

  /// Quick heuristic: if the URL already contains `f_auto` or `w_` between
  /// `upload/` and the file path, it has already been transformed.
  static bool _hasTransformations(String url) {
    const marker = '/upload/';
    final idx = url.indexOf(marker);
    if (idx == -1) return false;
    final segment = url.substring(idx + marker.length);
    // If there's a `/` before any file extension, there's likely a transform.
    final nextSlash = segment.indexOf('/');
    if (nextSlash == -1) return false;
    final potential = segment.substring(0, nextSlash);
    return potential.contains('f_auto') || potential.contains('w_');
  }
}
