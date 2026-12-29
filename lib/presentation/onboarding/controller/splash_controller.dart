import 'package:businessbuddy/utils/exported_path.dart';
import 'package:flutter/foundation.dart';

@lazySingleton
class SplashController extends GetxController {
  final expanded = false.obs;

  final transitionDuration = const Duration(seconds: 1);

  final _isNavigated = false.obs;

  final double bigFontSize = kIsWeb ? 234 : 160;

  Future<void> initialize() async {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (_isNavigated.value) return;

      await Future.delayed(const Duration(seconds: 1));

      if (_isNavigated.value) return;

      // Wait until initial deep link is resolved.
      final deepLinkController = Get.find<DeepLinkController>();

      await deepLinkController.initializedNew;

      if (_isNavigated.value) return;

      // Preserve existing notification navigation handling.
      if (NotificationService.hasHandledNotificationNavigation) {
        return;
      }

      expanded.value = true;

      final token = (await LocalStorage.getString('auth_key') ?? '').trim();

      final isOnboarded = await LocalStorage.getBool('isOnboarded') ?? false;

      final connectivityResult = await Connectivity().checkConnectivity();

      if (_isNavigated.value) return;

      if (connectivityResult.contains(ConnectivityResult.none)) {
        AllDialogs().noInternetDialog();
        return;
      }

      // Mark navigation as started.
      _isNavigated.value = true;

      // Process deep link before normal authentication navigation.
      final isDeepLinkHandled = deepLinkController.activateNavigation();

      if (isDeepLinkHandled) {
        // debugPrint('Deep link navigation completed');
        return;
      }

      // Normal authentication navigation.
      final isValidToken =
          token.isNotEmpty && token != 'null' && token != 'demo';

      if (isValidToken) {
        Get.offAllNamed(Routes.mainScreen);
      } else if (isOnboarded) {
        Get.offAllNamed(Routes.login);
      } else {
        Get.offAllNamed(Routes.onboarding);
      }
    });
  }
}

// @lazySingleton
// class SplashController extends GetxController {
//   final expanded = false.obs;
//   final transitionDuration = const Duration(seconds: 1);
//   final _isNavigated = false.obs;
//   final double bigFontSize = kIsWeb ? 234 : 160;
//
//   Future<void> initialize() async {
//     WidgetsBinding.instance.addPostFrameCallback((_) async {
//       if (_isNavigated.value) return;
//
//       await Future.delayed(const Duration(seconds: 1));
//       if (NotificationService.hasHandledNotificationNavigation) return;
//
//       expanded.value = true;
//
//       final token = (await LocalStorage.getString('auth_key') ?? '').trim();
//       final isOnboarded = await LocalStorage.getBool('isOnboarded') ?? false;
//       final connectivityResult = await (Connectivity().checkConnectivity());
//
//       if (connectivityResult.contains(ConnectivityResult.none)) {
//         AllDialogs().noInternetDialog();
//         return;
//       }
//       if (_isNavigated.value) return;
//       _isNavigated.value = true;
//
//       // 🔥 Clean token validation
//       final isValidToken =
//           token.isNotEmpty && token != "null" && token != "demo";
//
//       // 🔥 Navigation Logic (FIXED ORDER)
//       if (isValidToken) {
//         Get.offAllNamed(Routes.mainScreen);
//       } else if (isOnboarded) {
//         Get.offAllNamed(Routes.login);
//       } else {
//         Get.offAllNamed(Routes.onboarding);
//       }
//     });
//   }
// }
