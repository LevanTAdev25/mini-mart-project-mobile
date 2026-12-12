import 'package:get/get.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

abstract class BaseGetxController extends GetxController {
  final isLoadingOverlay = false.obs;
  final isShowLoading = false.obs;
  final textLoading = StringValue.empty.obs;
}
