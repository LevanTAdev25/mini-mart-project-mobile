import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/string_value.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BaseWidget(
      appBar: BaseAppBar(title: StringValue.dashboardTitle),
      body: const SizedBox.shrink(),
    );
  }
}
