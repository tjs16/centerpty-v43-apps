import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/features/auth/controllers/auth_controller.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/tab_button_widget.dart';
import 'package:sixam_mart_store/features/auth/domain/models/module_permission_model.dart';
import 'package:sixam_mart_store/features/profile/controllers/profile_controller.dart';
import 'package:sixam_mart_store/features/rental_module/reports/controllers/taxi_report_controller.dart';
import 'package:sixam_mart_store/features/rental_module/reports/earinig/screens/taxi_earning_report_screen.dart';
import 'package:sixam_mart_store/features/rental_module/reports/expense/screens/taxi_expense_screen.dart';
import 'package:sixam_mart_store/features/rental_module/reports/tax/screens/taxi_tax_report_screen.dart';
import 'package:sixam_mart_store/features/reports/controllers/report_tabs_controller.dart';
import 'package:sixam_mart_store/features/reports/domain/models/report_tab_model.dart';
import 'package:sixam_mart_store/features/reports/widgets/report_card_widget.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';
import 'package:sixam_mart_store/util/images.dart';
import 'package:sixam_mart_store/util/styles.dart';

/// Inside a store the reports are that store's; from the provider profile they cover every store,
/// split into the tabs `business/report-tabs` returns (order, rental and service modules).
class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {

  bool get _isBusinessLevel => Get.find<AuthController>().selectedStoreId == null;

  @override
  void initState() {
    super.initState();
    if(_isBusinessLevel) {
      // Each visit starts from the first tab and all stores.
      final ReportTabsController tabsController = Get.find<ReportTabsController>();
      tabsController.reset();
      tabsController.getReportTabs();
    } else if(Get.find<ProfileController>().modulePermission == null) {
      // Inside a store the cards follow its permissions, which may still be loading. At business level
      // (provider profile) there is no store profile to wait for: `getProfile` never sets them there.
      Get.find<ProfileController>().getProfile();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(title: 'reports'.tr),

      body: GetBuilder<ProfileController>(builder: (profileController) {
        final ModulePermissionModel? modulePermission = profileController.modulePermission;
        if(_isBusinessLevel) {
          return _BusinessReports(modulePermission: modulePermission);
        }
        if(modulePermission == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final bool earningReport = modulePermission.storeEarningReport ?? modulePermission.reportSection ?? false;
        final bool expenseReport = modulePermission.expenseReport ?? modulePermission.reportSection ?? false;
        final bool vatReport = modulePermission.vatReport ?? modulePermission.reportSection ?? false;
        final bool disbursementReport = modulePermission.disbursementReport ?? modulePermission.reportSection ?? false;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
          child: Column(children: [

            earningReport ? ReportCardWidget(
              title: 'earning_report'.tr,
              subtitle: 'revenue_overview'.tr,
              image: Images.expense,
              onTap: () {
                Get.toNamed(RouteHelper.getEarningRoute());
              },
            ) : const SizedBox(),
            SizedBox(height: earningReport ? Dimensions.paddingSizeDefault : 0),

            expenseReport ? ReportCardWidget(
              title: 'expense_report'.tr,
              subtitle: 'view_and_track_your_business_expenses_in_detail'.tr,
              image: Images.expense,
              onTap: () => Get.toNamed(RouteHelper.getExpenseRoute()),
            ) : const SizedBox(),
            SizedBox(height: expenseReport ? Dimensions.paddingSizeDefault : 0),

            vatReport ? ReportCardWidget(
              title: 'tax_report'.tr,
              subtitle: 'view_detailed_tax_calculations_and_payment_records'.tr,
              image: Images.taxReportIcon,
              onTap: () => Get.toNamed(RouteHelper.getTaxReportRoute()),
            ) : const SizedBox(),
            SizedBox(height: vatReport ? Dimensions.paddingSizeDefault : 0),

            disbursementReport ? ReportCardWidget(
              title: 'disbursement'.tr,
              subtitle: 'disbursement_history'.tr,
              image: Images.disbursementIcon,
              onTap: () => Get.toNamed(RouteHelper.getDisbursementRoute()),
            ) : const SizedBox(),

          ]),
        );
      }),
    );
  }
}

/// Business level: the tab and store pickers, then the reports of the picked tab.
class _BusinessReports extends StatelessWidget {
  final ModulePermissionModel? modulePermission;
  const _BusinessReports({required this.modulePermission});

  @override
  Widget build(BuildContext context) {
    final bool isOwner = Get.find<AuthController>().getUserType() == 'owner';
    // Without a loaded role an employee has nothing to show; the owner has no role and sees everything.
    bool can(bool? allowed) => modulePermission == null ? isOwner : (allowed ?? false);

    return GetBuilder<ReportTabsController>(builder: (tabsController) {
      if(!tabsController.isLoaded) {
        return const Center(child: CircularProgressIndicator());
      }
      final String tab = tabsController.tabKey;

      // Which key each report needs per tab (backend, 2026-11-10): rental reports need `report`;
      // service earning needs `report`, its expense and VAT their own keys; order uses its own keys.
      final bool earning = tab == 'order' ? can(modulePermission?.storeEarningReport) : can(modulePermission?.report);
      final bool expense = tab == 'rental' ? can(modulePermission?.report) : can(modulePermission?.expenseReport);
      final bool vat = tab == 'rental' ? can(modulePermission?.report) : can(modulePermission?.vatReport);
      final bool disbursement = can(modulePermission?.disbursementReport);

      return SingleChildScrollView(
        padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          if(tabsController.showTabBar) ...[
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tabsController.tabs!.length,
                separatorBuilder: (context, index) => const SizedBox(width: Dimensions.paddingSizeSmall),
                itemBuilder: (context, index) => TabButtonWidget(
                  label: tabsController.tabs![index].label,
                  isSelected: tabsController.tabs![index].key == tab,
                  onTap: () => tabsController.selectTab(index),
                ),
              ),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],

          if((tabsController.selectedTab?.stores.length ?? 0) > 1) ...[
            _StorePicker(tab: tabsController.selectedTab!, selectedStoreId: tabsController.storeId, onChanged: tabsController.selectStore),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],

          if(earning) ...[
            ReportCardWidget(
              title: 'earning_report'.tr,
              subtitle: 'revenue_overview'.tr,
              image: Images.expense,
              onTap: () => _open(tab, order: () => Get.toNamed(RouteHelper.getEarningRoute()),
                  rental: () => Get.to(() => const TaxiEarningReportScreen()), service: () => Get.toNamed(RouteHelper.getServiceEarningReportRoute())),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],

          if(expense) ...[
            ReportCardWidget(
              title: 'expense_report'.tr,
              subtitle: 'view_and_track_your_business_expenses_in_detail'.tr,
              image: Images.expense,
              onTap: () => _open(tab, order: () => Get.toNamed(RouteHelper.getExpenseRoute()),
                  rental: () => Get.to(() => const TaxiExpenseScreen()), service: () => Get.toNamed(RouteHelper.getServiceExpenseReportRoute())),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],

          if(vat) ...[
            ReportCardWidget(
              title: 'tax_report'.tr,
              subtitle: 'view_detailed_tax_calculations_and_payment_records'.tr,
              image: Images.taxReportIcon,
              onTap: () => _open(tab, order: () => Get.toNamed(RouteHelper.getTaxReportRoute()),
                  rental: () => Get.to(() => const TaxiTaxReportScreen()), service: () => Get.toNamed(RouteHelper.getServiceTaxReportRoute())),
            ),
            const SizedBox(height: Dimensions.paddingSizeDefault),
          ],

          // Payouts belong to the vendor, not a store or a module: the tab and store pickers do not apply.
          if(disbursement)
            ReportCardWidget(
              title: 'disbursement'.tr,
              subtitle: 'disbursement_history'.tr,
              image: Images.disbursementIcon,
              onTap: () => Get.toNamed(RouteHelper.getDisbursementRoute()),
            ),

        ]),
      );
    });
  }

  /// Opens the screen of the picked tab. The rental reports are told they cover all stores, so they
  /// send no `restaurant_id`; the picked store goes out as `store_id` through `ReportScopeHelper`.
  void _open(String tab, {required VoidCallback order, required VoidCallback rental, required VoidCallback service}) {
    switch(tab) {
      case 'rental':
        Get.find<TaxiReportController>().setAllStores(true);
        rental();
        break;
      case 'service':
        service();
        break;
      default:
        order();
    }
  }
}

class _StorePicker extends StatelessWidget {
  final ReportTabModel tab;
  final int? selectedStoreId;
  final ValueChanged<int?> onChanged;
  const _StorePicker({required this.tab, required this.selectedStoreId, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Dimensions.paddingSizeDefault),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(Dimensions.radiusDefault),
        border: Border.all(color: Theme.of(context).disabledColor.withValues(alpha: 0.4)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int?>(
          value: selectedStoreId,
          isExpanded: true,
          items: [
            DropdownMenuItem<int?>(value: null, child: Text('all_stores'.tr, style: robotoRegular)),
            for(final ReportTabStore store in tab.stores)
              DropdownMenuItem<int?>(value: store.id, child: Text(store.name, style: robotoRegular, overflow: TextOverflow.ellipsis)),
          ],
          onChanged: onChanged,
        ),
      ),
    );
  }
}
