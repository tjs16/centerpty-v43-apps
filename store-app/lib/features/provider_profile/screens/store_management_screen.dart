import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/controllers/store_management_controller.dart';
import 'package:sixam_mart_store/features/provider_profile/widgets/managed_store_list_widget.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/styles.dart';

class StoreManagementScreen extends StatefulWidget {
  /// Opens on the requested list, e.g. right after a new store was paid for and awaits approval.
  final bool showRequested;
  const StoreManagementScreen({super.key, this.showRequested = false});

  @override
  State<StoreManagementScreen> createState() => _StoreManagementScreenState();
}

class _StoreManagementScreenState extends State<StoreManagementScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.showRequested ? 1 : 0);
    // After the first frame, so the lists' immediate notify never lands mid-build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final StoreManagementController controller = Get.find<StoreManagementController>();
      controller.getStoreList(StoreManagementController.approved, search: '');
      controller.getStoreList(StoreManagementController.requested, search: '');
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool isOwner = Get.find<AuthController>().getUserType() == 'owner';
    final bool canStoreManagement = isOwner || (Get.find<ProfileController>().modulePermission?.storeManagement ?? true);
    if (!canStoreManagement) {
      return Scaffold(
        appBar: CustomAppBarWidget(title: 'store_management'.tr),
        body: Center(child: Text('you_have_no_permission_to_access_this_feature'.tr, style: robotoMedium)),
      );
    }

    return Scaffold(
      appBar: CustomAppBarWidget(title: 'store_management'.tr),

      body: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
          child: TabBar(
            controller: _tabController,
            labelColor: Theme.of(context).primaryColor,
            unselectedLabelColor: Theme.of(context).hintColor,
            indicatorColor: Theme.of(context).primaryColor,
            indicatorWeight: 3,
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Theme.of(context).disabledColor.withValues(alpha: 0.2),
            dividerHeight: 1,
            labelStyle: robotoMedium.copyWith(fontSize: Dimensions.fontSizeDefault),
            unselectedLabelStyle: robotoRegular.copyWith(fontSize: Dimensions.fontSizeDefault),
            tabs: [
              Tab(text: 'store_list'.tr),
              Tab(text: 'requested_list'.tr),
            ],
          ),
        ),

        Expanded(child: TabBarView(
          controller: _tabController,
          children: const [
            ManagedStoreListWidget(type: StoreManagementController.approved),
            ManagedStoreListWidget(type: StoreManagementController.requested),
          ],
        )),
      ]),

      floatingActionButton: FloatingActionButton(
        onPressed: () => Get.toNamed(RouteHelper.getRestaurantRegistrationRoute()),
        child: const Icon(Icons.add),
      ),
    );
  }
}
