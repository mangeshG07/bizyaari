import 'package:businessbuddy/presentation/home_screen/view/home_gate.dart';

import '../../../utils/exported_path.dart';

@lazySingleton
class NavigationController extends GetxController {
  final currentIndex = 0.obs;
  final topTabIndex = 1.obs;
  final isTopTabSelected = false.obs;
  final RxBool isSubPageOpen = false.obs;

  // 🔹 Stack of pages
  final RxList<Widget> _pageStack = <Widget>[const HomeGateScreen()].obs;

  // 🔹 Public getter
  List<Widget> get pageStack => _pageStack;

  static final List<Widget> widgetOptions = <Widget>[
    const HomeGateScreen(),
    const InboxList(),
    const BusinessPartner(),
    const SpecialOffer(),
  ];

  // 🔹 Bottom nav handling
  void updateBottomIndex(int index) {
    currentIndex.value = index;
    isTopTabSelected.value = false;
    isSubPageOpen.value = false;
    _pageStack.clear();

    switch (index) {
      case 0:
        _pageStack.add(const HomeGateScreen());
        // topTabIndex.value = 1;
        // isTopTabSelected.value = true;
        break;
      case 1:
        _pageStack.add(const InboxList());
        break;
      case 2:
        _pageStack.add(const BusinessPartner());
        break;
      case 3:
        _pageStack.add(const SpecialOffer());
        break;
    }
  }

  // 🔹 Top tab selection
  void updateTopTab(int index, {bool autoLoadFeed = true}) {
    topTabIndex.value = index;
    isTopTabSelected.value = true;
    isSubPageOpen.value = false;
    currentIndex.value = -1;

    switch (index) {
      case 0:
        _pageStack
          ..clear()
          ..add(const Explorer());
        break;
      case 1:
        _pageStack
          ..clear()
          ..add(NewFeed(autoLoad: autoLoadFeed));
        break;
      case 2:
        _pageStack
          ..clear()
          ..add(const LboScreen());
        break;
    }
  }

  // 🔹 Open any subpage (like chat detail)
  void openSubPage(Widget page) {
    isSubPageOpen.value = true;
    _pageStack.add(page);
  }

  // 🔹 Go back to previous screen
  void goBack() {
    if (_pageStack.length > 1) {
      _pageStack.removeLast();
      if (_pageStack.length == 1) {
        isSubPageOpen.value = false;
      }
    } else {
      Get.back();
    }
  }

  // 🔹 Back to home tab (Explorer)
  void backToHome() async {
    _pageStack
      ..clear()
      ..add(const NewFeed());

    isSubPageOpen.value = false;
    topTabIndex.value = 1;
    isTopTabSelected.value = true;

    // Explicitly refresh feed API
    await getIt<FeedsController>().getFeeds(isRefresh: true, showLoading: true);
  }

  //custom Tab data//
  final exploreKey = GlobalKey();
  final feedsKey = GlobalKey();
  final myBusinessKey = GlobalKey();
  final businessPartnerKey = GlobalKey();
  var isShowcaseRunning = false.obs;
  late List<Map<String, dynamic>> tabs;

  // Future<void> initShowcase() async {
  //   final isDone = await LocalStorage.getBool('intro_done') ?? false;
  //
  //   if (!isDone) {
  //     WidgetsBinding.instance.addPostFrameCallback((_) {
  //       Future.delayed(const Duration(milliseconds: 300), () {
  //         startTopShowcase();
  //       });
  //     });
  //   }
  //   // WidgetsBinding.instance.addPostFrameCallback((_) {
  //   //   // if (!mounted) return;
  //   //   ShowcaseView.get().startShowCase([exploreKey, feedsKey, myBusinessKey]);
  //   // });
  // }

  /// 🔥 TOP SHOWCASE
  void startTopShowcase() {
    if (isShowcaseRunning.value) return;

    isShowcaseRunning.value = true;

    ShowcaseView.get().startShowCase([exploreKey, feedsKey, myBusinessKey]);
  }

  /// 🔥 Start Bottom Showcase
  void startBottomShowcase() {
    Future.delayed(const Duration(milliseconds: 400), () {
      ShowcaseView.get().startShowCase([businessPartnerKey]);
    });
  }

  Future<void> redirectToFeedsFromDeepLink() async {
    try {
      // debugPrint('========== DEEP LINK REDIRECT START ==========');
      // debugPrint('Current route: ${Get.currentRoute}');

      // Always clear the deep-link/details route and enter the named main
      // route. A widget route opened with Get.offAll can leave currentRoute
      // pointing at the previous named route, so checking currentRoute here
      // can leave the user on the wrong page.
      // debugPrint('Opening MainScreen...');
      unawaited(Get.offAllNamed(Routes.mainScreen));

      // Get.offAllNamed returns a Future that completes when the new route is
      // later removed. Do not await it here; wait for the route to become
      // current instead, then let its first frame mount HomeGateScreen.
      for (
        var attempt = 0;
        attempt < 100 && Get.currentRoute != Routes.mainScreen;
        attempt++
      ) {
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      if (Get.currentRoute != Routes.mainScreen) {
        throw StateError('MainScreen route did not become current.');
      }
      await WidgetsBinding.instance.endOfFrame;
      // debugPrint('MainScreen is now current.');

      // A cold-start deep link skips the normal HomeGate flow. Let it finish
      // location setup before requesting feeds, otherwise the request may use
      // unset/default coordinates.
      final homeGateController = getIt<HomeGateController>();
      while (!homeGateController.isReady.value &&
          !homeGateController.hasError.value) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }

      // debugPrint(
      //   'HomeGate initialization finished. '
      //   'Ready: ${homeGateController.isReady.value}, '
      //   'error: ${homeGateController.hasError.value}',
      // );

      // Use the same tab action as a user tapping Feeds. This keeps tab state
      // and the visible page stack in sync.
      updateTopTab(1, autoLoadFeed: false);

      // Wait until NewFeed is mounted before loading. The auto load is disabled
      // for this instance so the cold-start redirect makes exactly one request.
      await WidgetsBinding.instance.endOfFrame;

      // debugPrint('NewFeed rendered successfully.');

      await getIt<FeedsController>().getFeeds(
        isRefresh: true,
        showLoading: true,
      );

      // debugPrint(
      //   'Feeds API completed. Total feeds: '
      //   '${getIt<FeedsController>().feedList.length}',
      // );
      // debugPrint('========== DEEP LINK REDIRECT END ==========');
    } catch (_) {
      // debugPrint('DEEP LINK REDIRECT ERROR: $e');
      // debugPrintStack(stackTrace: stackTrace);
    }
  }
}
