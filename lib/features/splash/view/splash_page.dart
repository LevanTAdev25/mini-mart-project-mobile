import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [Text("Splash page"), _buildButton()],
          ),
        ),
      ),
    );
  }

  Widget _buildButton() {
    return ElevatedButton(
      onPressed: () => Get.toNamed(AppPages.login),
      child: Text("sang man login"),
    );
  }
}
