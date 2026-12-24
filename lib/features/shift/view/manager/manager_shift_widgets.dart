import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/manager_widgets.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/manager_shift_strings.dart';
import 'package:mini_mart_flutter/core/service/auth_service.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/shift/view/shift_result_view.dart';

String managerName() {
  final user = Get.find<AuthService>().getToken()?.user;
  return user?.fullName ?? user?.username ?? ManagerShiftStrings.managerRole;
}

DateTime _local(DateTime instant) =>
    instant.toUtc().add(const Duration(hours: 7));

String _two(int value) => value.toString().padLeft(2, '0');

String shiftDate(DateTime instant) {
  final date = _local(instant);
  return '${_two(date.day)}/${_two(date.month)}/${date.year}';
}

String shiftDay(DateTime instant) {
  final date = _local(instant);
  return '${_two(date.day)}/${_two(date.month)}';
}

String shiftHour(DateTime instant) {
  final date = _local(instant);
  return '${_two(date.hour)}:${_two(date.minute)}';
}

String shiftMonth(DateTime instant) {
  final date = _local(instant);
  return '${ManagerShiftStrings.month} ${_two(date.month)}/${date.year}';
}

String signedMoney(int amount) =>
    amount > 0 ? '+${shiftMoney(amount)}' : shiftMoney(amount);

Color varianceColor(int variance) {
  if (variance < 0) return BaseColor.tetRedIcon;
  if (variance > 0) return BaseColor.tetAmberIcon;
  return BaseColor.posGreen;
}

class ManagerShiftCard extends StatelessWidget {
  const ManagerShiftCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space10,
      children: children,
    ),
  );
}

class ManagerPersonHeader extends StatelessWidget {
  const ManagerPersonHeader({
    super.key,
    required this.name,
    required this.subtitle,
    this.badge,
  });

  final String name;
  final String subtitle;
  final Widget? badge;

  String get _initials {
    final words = name.trim().split(RegExp(r'\s+'));
    if (words.first.isEmpty) return '';
    if (words.length == 1) return words.first.characters.take(2).toString();
    return '${words[words.length - 2].characters.first}'
        '${words.last.characters.first}';
  }

  @override
  Widget build(BuildContext context) => Row(
    spacing: BaseSpacing.space12,
    children: [
      CircleAvatar(
        radius: 23,
        backgroundColor: BaseColor.tetGreeting,
        child: Text(
          _initials.toUpperCase(),
          style: BaseTextStyles.sectionTitle.copyWith(
            color: BaseColor.tetCrimsonText,
          ),
        ),
      ),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: BaseTextStyles.sectionTitle),
            Text(subtitle, style: BaseTextStyles.caption),
          ],
        ),
      ),
      ?badge,
    ],
  );
}

/// Centered icon, heading, amount and caption used by result screens.
class ManagerResultHero extends StatelessWidget {
  const ManagerResultHero({
    super.key,
    required this.icon,
    required this.heading,
    this.amount,
    this.caption,
  });

  final IconData icon;
  final String heading;
  final String? amount;
  final String? caption;

  @override
  Widget build(BuildContext context) => ManagerProductCard(
    child: Column(
      spacing: BaseSpacing.space10,
      children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: BaseColor.tetCreamSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: BaseColor.posGreen),
        ),
        Text(
          heading,
          textAlign: TextAlign.center,
          style: BaseTextStyles.screenTitle,
        ),
        if (amount case final value?)
          Text(
            value,
            style: BaseTextStyles.metric.copyWith(color: BaseColor.posGreen),
          ),
        if (caption case final value?)
          Text(
            value,
            textAlign: TextAlign.center,
            style: BaseTextStyles.caption,
          ),
      ],
    ),
  );
}

class ManagerShiftSkeleton extends StatelessWidget {
  const ManagerShiftSkeleton({super.key});

  @override
  Widget build(BuildContext context) => BaseSkeleton(
    placeholder: Column(
      spacing: BaseSpacing.space12,
      children: [
        BaseSkeleton.block(height: 150, radius: 18),
        BaseSkeleton.block(height: 110, radius: 18),
      ],
    ),
    child: const SizedBox(height: 272, width: double.infinity),
  );
}

class ManagerShiftMessage extends StatelessWidget {
  const ManagerShiftMessage(this.message, {super.key, this.title});

  final String message;
  final String? title;

  @override
  Widget build(BuildContext context) => ManagerShiftCard(
    children: [
      if (title case final value?)
        Text(value, style: BaseTextStyles.sectionTitle),
      Text(
        message,
        style: BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
      ),
    ],
  );
}

/// Variance row shared by reconciliation cards.
Widget varianceRow(int variance) => ManagerInfoRow(
  ManagerShiftStrings.difference,
  signedMoney(variance),
  valueColor: varianceColor(variance),
  emphasized: true,
);
