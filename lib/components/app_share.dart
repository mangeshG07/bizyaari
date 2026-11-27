import 'package:businessbuddy/utils/exported_path.dart';

enum ShareEntityType { post, offer }

class AppShare {
  static const String _baseUrl = AllUrl.base;

  /// Generate share link
  static String generateLink({
    required ShareEntityType type,
    required String id,
    required String slug,
    required String code,
  }) {
    switch (type) {
      case ShareEntityType.post:
        // return '$_baseUrl/$slug/post/$id';
        return '$_baseUrl/$slug/post/$code';
      case ShareEntityType.offer:
        return '$_baseUrl/$slug/offer/$code';
      // return '$_baseUrl/$slug/offer/$id';
    }
  }

  /// Share link
  static Future<void> share({
    required ShareEntityType type,
    required String id,
    required String slug,
    required String code,
  }) async {
    final link = generateLink(type: type, id: id, slug: slug, code: code);

    await SharePlus.instance.share(ShareParams(text: link));
  }
}
