import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_size.dart';

Future<void> showBaseBottomSheet(
  BuildContext context,
  WidgetBuilder builder, {
  bool dismissible = false,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  enableDrag: dismissible,
  showDragHandle: dismissible,
  isDismissible: dismissible,
  constraints: dismissible
      ? BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .92)
      : null,
  backgroundColor: BaseColor.white,
  clipBehavior: Clip.antiAlias,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(
      top: Radius.circular(BaseSize.radius24),
    ),
  ),
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, dismissible ? 0 : 12, 20, 18),
        child: builder(context),
      ),
    ),
  ),
);
