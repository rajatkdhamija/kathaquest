import 'package:flutter/services.dart';

/// Where a piece of media can be read from.
sealed class ResolvedMedia {
  const ResolvedMedia(this.path);

  final String path;
}

final class AssetMedia extends ResolvedMedia {
  const AssetMedia(super.path);
}

final class FileMedia extends ResolvedMedia {
  const FileMedia(super.path);
}

/// Turns a content media path (a Firebase Storage path such as
/// `audio/en/ramayana-04-setu-s1.mp3`, or a bundled `assets/...` path) into something
/// playable or drawable. Returns null when the media is not available yet.
abstract interface class MediaResolver {
  Future<ResolvedMedia?> resolve(String? path);
}

/// Media bundled with the app. A Storage path is also looked up under
/// `assets/`, so recordings can ship inside the app for offline use.
final class BundledMediaResolver implements MediaResolver {
  BundledMediaResolver({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Future<Set<String>>? _assets;

  Future<Set<String>> _loadAssets() async {
    final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
    return manifest.listAssets().toSet();
  }

  @override
  Future<ResolvedMedia?> resolve(String? path) async {
    if (path == null || path.isEmpty) return null;
    final assets = await (_assets ??= _loadAssets());
    final assetPath = path.startsWith('assets/') ? path : 'assets/$path';
    return assets.contains(assetPath) ? AssetMedia(assetPath) : null;
  }
}
