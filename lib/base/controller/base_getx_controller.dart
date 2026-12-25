import 'package:get/get.dart';
import 'package:mini_mart_flutter/core/service/network_status_service.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

abstract class BaseGetxController extends GetxController {
  // Some controllers outlive their route in a dashboard tab.
  int lastNetworkRecovery = Get.isRegistered<NetworkStatusService>()
      ? Get.find<NetworkStatusService>().recovery.value
      : 0;

  final isLoadingOverlay = false.obs;
  final isShowLoading = false.obs;
  final textLoading = StringValue.empty.obs;
}
