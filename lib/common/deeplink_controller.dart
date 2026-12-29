import '../utils/exported_path.dart';

class DeepLinkController extends GetxController {
  final AppLinks _appLinks = AppLinks();

  StreamSubscription<Uri>? _linkSubscription;

  late Future<void> _initialization;

  Uri? _pendingUri;

  bool _navigationReady = false;

  Future<void> get initializedNew => _initialization;

  @override
  void onInit() {
    super.onInit();
    _initialization = _initDeepLinks();
  }

  // ---------------------------------------------------------------------------
  // INITIALIZE
  // ---------------------------------------------------------------------------

  Future<void> _initDeepLinks() async {
    // Listen first so links are not missed during initialization.
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) {
        // debugPrint('Received Deep Link: $uri');
        _receiveDeepLink(uri);
      },
      onError: (error) {
        // debugPrint('Deep Link Error: $error');
      },
    );

    // Cold start: app opened through a deep link.
    try {
      final initialLink = await _appLinks.getInitialLink();

      if (initialLink != null) {
        // debugPrint('Initial Deep Link: $initialLink');
        _receiveDeepLink(initialLink);
      }
    } catch (e) {
      // debugPrint('Initial Link Error: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // RECEIVE
  // ---------------------------------------------------------------------------

  void _receiveDeepLink(Uri uri) {
    if (_parseDeepLink(uri) == null) {
      // debugPrint('Unsupported Deep Link: $uri');
      return;
    }

    _pendingUri = uri;

    // App already initialized: navigate immediately.
    if (_navigationReady) {
      _navigatePendingLink();
    }
  }

  // ---------------------------------------------------------------------------
  // PARSE
  // ---------------------------------------------------------------------------

  Map<String, String>? _parseDeepLink(Uri uri) {
    final segments = uri.pathSegments;

    final typeIndex = segments.indexWhere(
      (value) => value == 'post' || value == 'offer',
    );

    if (typeIndex < 1 || typeIndex + 1 >= segments.length) {
      return null;
    }

    final slug = segments[typeIndex - 1];
    final type = segments[typeIndex];
    final id = segments[typeIndex + 1];

    if (slug.isEmpty || id.isEmpty) return null;

    return {'slug': slug, 'type': type, 'id': id};
  }

  // ---------------------------------------------------------------------------
  // ACTIVATE NAVIGATION AFTER SPLASH
  // Returns true if a deep link was handled.
  // ---------------------------------------------------------------------------

  bool activateNavigation() {
    _navigationReady = true;

    return _navigatePendingLink();
  }

  // ---------------------------------------------------------------------------
  // NAVIGATE
  // ---------------------------------------------------------------------------

  bool _navigatePendingLink() {
    final uri = _pendingUri;

    if (uri == null) return false;

    final data = _parseDeepLink(uri);

    if (data == null) {
      _pendingUri = null;
      return false;
    }

    _pendingUri = null;

    // final slug = data['slug']!;
    final type = data['type']!;
    final id = data['id']!;

    // debugPrint('Deep Link Slug: $slug');
    // debugPrint('Deep Link Type: $type');
    // debugPrint('Deep Link ID: $id');

    if (type == 'post') {
      Get.offAll(
        () => InstagramPostView(postId: id, refresh: () {}, isFrom: 'deep'),
      );

      return true;
    }

    if (type == 'offer') {
      Get.offAll(
        () => InstagramOfferView(
          offerId: id,
          refresh: () async {},
          isFrom: 'deep',
        ),
      );

      return true;
    }

    return false;
  }

  // ---------------------------------------------------------------------------
  // DISPOSE
  // ---------------------------------------------------------------------------

  @override
  void onClose() {
    _linkSubscription?.cancel();
    super.onClose();
  }
}

// class DeepLinkController extends GetxController {
//   final AppLinks _appLinks = AppLinks();
//
//   @override
//   void onInit() {
//     super.onInit();
//     _initDeepLinks();
//   }
//
//   void _initDeepLinks() async {
//     try {
//       final initialLink = await _appLinks.getInitialLinkString();
//       if (initialLink != null) {
//         _handleDeepLink(Uri.parse(initialLink.toString()));
//       }
//     } catch (_) {}
//
//     _appLinks.uriLinkStream.listen((Uri? uri) {
//       if (uri != null) _handleDeepLink(Uri.parse(uri.toString()));
//     }, onError: (_) {});
//   }
//
//   void _handleDeepLink(Uri uri) {
//     if (uri.pathSegments.length < 3) return;
//
//     final type = uri.pathSegments[1];
//     final id = uri.pathSegments[2];
//
//     NotificationService.hasHandledNotificationNavigation = true;
//
//     if (type == 'post') {
//       Get.to(
//         () => InstagramPostView(postId: id, refresh: () {}, isFrom: 'deep'),
//       );
//     }
//
//     if (type == 'offer') {
//       Get.to(
//         () => InstagramOfferView(
//           offerId: id,
//           refresh: () async {},
//           isFrom: 'deep',
//         ),
//       );
//     }
//   }
//
//   // void _handleDeepLink(String link) {
//   //   Uri uri = Uri.parse(link);
//   //   String? id;
//   //
//   //   // ✅ Handle https://maharashtrajagran.com/newsDetails/{id}
//   //   if (uri.scheme.startsWith('https') &&
//   //       uri.host == 'businessbuddy.deepmindsit.com') {
//   //     id = uri.pathSegments.last;
//   //     // if (uri.pathSegments.contains("newsDetails")) {
//   //     //   id = uri.pathSegments.last;
//   //     // }
//   //   }
//   //   // ✅ Handle custom scheme: mjagran://news/details/{id}
//   //   else if (uri.scheme == 'mjagran' &&
//   //       uri.pathSegments.isNotEmpty &&
//   //       uri.pathSegments.first == "news" &&
//   //       uri.pathSegments.length > 2 &&
//   //       uri.pathSegments[1] == "details") {
//   //     id = uri.pathSegments[2];
//   //   }
//   //
//   //   if (id != null) {
//   //     NotificationService.hasHandledNotificationNavigation = true;
//   //
//   //     // Get.toNamed(Routes.newsDetails, arguments: {'newsId': id});
//   //   }
//   // }
// }
