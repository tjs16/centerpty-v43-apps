import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:sixam_mart_store/common/widgets/custom_app_bar_widget.dart';
import 'package:sixam_mart_store/common/widgets/paginated_list_widget.dart';
import 'package:sixam_mart_store/features/prescription_request/controllers/prescription_request_controller.dart';
import 'package:sixam_mart_store/features/prescription_request/domain/models/prescription_request_model.dart';
import 'package:sixam_mart_store/features/prescription_request/widgets/prescription_request_card_widget.dart';
import 'package:sixam_mart_store/helper/route_helper.dart';
import 'package:sixam_mart_store/util/dimensions.dart';

class PrescriptionRequestListScreen extends StatefulWidget {
  const PrescriptionRequestListScreen({super.key});

  @override
  State<PrescriptionRequestListScreen> createState() => _PrescriptionRequestListScreenState();
}

class _PrescriptionRequestListScreenState extends State<PrescriptionRequestListScreen> {

  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    Get.find<PrescriptionRequestController>().getRequestList(offset: 1, reload: true);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(

      appBar: CustomAppBarWidget(title: 'prescription_request_list'.tr),

      body: GetBuilder<PrescriptionRequestController>(builder: (prescriptionRequestController) {
        final List<PrescriptionRequestModel>? requestList = prescriptionRequestController.requestList;

        return requestList == null ? const Center(child: CircularProgressIndicator()) : RefreshIndicator(
          onRefresh: () async {
            await prescriptionRequestController.getRequestList(offset: 1);
          },
          child: SingleChildScrollView(
            controller: _scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(Dimensions.paddingSizeDefault),
            /// The empty state sits inside the scroll view so it can still be pulled to refresh.
            child: requestList.isEmpty ? SizedBox(
              height: context.height * 0.7,
              child: Center(child: Text('no_data_found'.tr)),
            ) : Center(child: SizedBox(
              width: Dimensions.webMaxWidth,
              child: PaginatedListWidget(
                scrollController: _scrollController,
                onPaginate: (int? offset) async => await prescriptionRequestController.getRequestList(offset: offset!),
                totalSize: prescriptionRequestController.totalSize,
                offset: prescriptionRequestController.offset,
                productView: ListView.builder(
                  itemCount: requestList.length,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemBuilder: (context, index) {
                    final PrescriptionRequestModel request = requestList[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: Dimensions.paddingSizeDefault),
                      child: PrescriptionRequestCardWidget(
                        request: request,
                        onTap: request.id == null ? null : () => Get.toNamed(RouteHelper.getPrescriptionRequestDetailsRoute(id: request.id!)),
                      ),
                    );
                  },
                ),
              ),
            )),
          ),
        );
      }),
    );
  }
}
