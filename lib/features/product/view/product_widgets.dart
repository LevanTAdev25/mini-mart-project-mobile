import 'package:mini_mart_flutter/base/dialog/base_confirm_dialog.dart';
import 'package:mini_mart_flutter/const/manager_account_strings.dart';
import 'package:mini_mart_flutter/base/responsive/base_adaptive_row.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/base/widget/base_widget.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_spacing.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';

class ProductLayout extends StatelessWidget {
  const ProductLayout({
    super.key,
    required this.title,
    required this.body,
    this.footer,
    this.onBack,
  });

  final String title;
  final Widget body;
  final Widget? footer;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => BaseWidget(
    appBar: BaseAppBar.section(title: title, onBack: onBack),
    backgroundColor: BaseColor.canvas,
    footer: footer,
    body: body,
  );
}

class ProductHeading extends StatelessWidget {
  const ProductHeading({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  final String eyebrow;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: BaseTextStyles.button.copyWith(color: BaseColor.primary),
        ),
        Text(title, style: BaseTextStyles.screenTitle),
        const SizedBox(height: BaseSpacing.space4),
        Text(subtitle, style: BaseTextStyles.caption),
      ],
    );
  }
}

class ProductPanel extends StatelessWidget {
  const ProductPanel({
    super.key,
    required this.child,
    this.color = BaseColor.surface,
  });

  final Widget child;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(BaseSpacing.space12),
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(BaseSpacing.space14),
      border: Border.all(color: BaseColor.outline),
    ),
    child: child,
  );
}

class ProductField extends BaseTextFormField {
  const ProductField({
    super.key,
    required super.label,
    required TextEditingController super.controller,
    super.validator,
    super.keyboardType,
    super.inputFormatters,
    super.suffixIcon,
  }) : super(hintText: StringValue.empty);
}

class StockThresholdPanel extends StatelessWidget {
  const StockThresholdPanel(this.controller, {super.key});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => ProductPanel(
    color: BaseColor.peach,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: BaseSpacing.space8,
      children: [
        const Row(
          spacing: BaseSpacing.space8,
          children: [
            Icon(Icons.notifications_none_rounded, color: BaseColor.deepPurple),
            Expanded(child: ProductSection(title: ProductStrings.alert)),
          ],
        ),
        ProductField(
          label: ProductStrings.threshold,
          controller: controller,
          validator: ProductInput.threshold,
          keyboardType: TextInputType.number,
        ),
        Text(
          ProductStrings.alertHint,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    ),
  );
}

class UnitPreview extends StatelessWidget {
  const UnitPreview({
    super.key,
    required this.name,
    required this.rate,
    this.base = StringValue.empty,
    this.baseController,
  });
  final TextEditingController name, rate;
  final String base;
  final TextEditingController? baseController;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([name, rate, baseController]),
    builder: (context, _) {
      final title = name.text.trim();
      final unit = baseController?.text.trim() ?? base;
      final value = int.tryParse(rate.text.trim());
      if (title.isEmpty || unit.isEmpty || value == null || value < 1) {
        return const SizedBox.shrink();
      }
      return Text(
        ProductStrings.conversion(title, value, unit),
        style: Theme.of(context).textTheme.bodySmall,
      );
    },
  );
}

class ProductFields extends StatelessWidget {
  const ProductFields({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => BaseAdaptiveRow(
    minWidth: 300,
    spacing: BaseSpacing.space12,
    children: children,
  );
}

class ProductSection extends StatelessWidget {
  const ProductSection({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: BaseTextStyles.itemTitle)),
      if (trailing case final label?)
        Text(
          label,
          style: BaseTextStyles.itemTitle.copyWith(color: BaseColor.primary),
        ),
    ],
  );
}

Widget _productSummary(Product product) => Container(
  padding: const EdgeInsets.all(BaseSpacing.space12),
  decoration: BoxDecoration(
    color: BaseColor.posChip,
    borderRadius: BorderRadius.circular(12),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: BaseSpacing.space4,
    children: [
      Text(product.name, style: BaseTextStyles.itemTitle),
      Text(
        [
          product.sku,
          if (product.availableBaseQty case final qty?)
            '$qty ${product.baseUnit}',
          ProductStrings.importUnits(product.units.length),
        ].join(' · '),
        style: BaseTextStyles.caption,
      ),
    ],
  ),
);

Future<bool> confirmRestore(
  BuildContext context,
  Product product, {
  bool duplicate = false,
}) => showBaseConfirm(
  context,
  title: duplicate
      ? ProductStrings.duplicate
      : ManagerAccountStrings.restoreTitle,
  message: duplicate
      ? ProductStrings.duplicateHint
      : ProductStrings.restoreHint,
  summary: _productSummary(product),
  details: [
    for (final unit in product.units)
      (
        unit.name,
        '${ProductInput.displayMoney(unit.price)} ${ProductStrings.currency}',
      ),
  ],
  confirmLabel: ProductStrings.restore,
  icon: Icons.storefront_outlined,
  positive: true,
);

Future<bool> confirmDeactivate(BuildContext context, Product product) =>
    showBaseConfirm(
      context,
      title: ManagerAccountStrings.deactivateTitle,
      message: ProductStrings.deactivateHint,
      summary: _productSummary(product),
      confirmLabel: ProductStrings.stopBusiness,
      icon: Icons.remove_shopping_cart_outlined,
      danger: true,
    );

void showProductMessage(
  BuildContext context,
  String message, {
  BaseSnackBarType type = BaseSnackBarType.info,
}) => BaseSnackBar.show(context, message, type: type);

abstract class BaseProductForm<T extends StatefulWidget> extends State<T> {
  final formKey = GlobalKey<FormState>();
  bool saving = false;
  String? error;

  ProductController get products;

  Widget formPage({
    required String title,
    required String action,
    required VoidCallback onSubmit,
    required List<Widget> fields,
    IconData? actionIcon,
    bool canSave = true,
    bool showFooter = true,
    Widget? navigation,
  }) => PopScope(
    canPop: !saving,
    child: ProductLayout(
      title: title,
      footer: showFooter
          ? _footer(action, canSave ? onSubmit : null, actionIcon)
          : navigation,
      body: _formBody(fields),
    ),
  );

  Widget _formBody(List<Widget> fields) => IgnorePointer(
    ignoring: saving,
    child: Form(
      key: formKey,
      child: ListView(
        padding: BaseSpacing.employeeAccountBody,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: BaseSpacing.space12,
            children: fields,
          ),
        ],
      ),
    ),
  );

  Widget _footer(String label, VoidCallback? onSubmit, IconData? icon) =>
      Material(
        color: BaseColor.surface,
        child: SafeArea(
          top: false,
          minimum: BaseSpacing.employeeAccountFooter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: BaseSpacing.space8,
            children: [
              if (error case final message?)
                Text(
                  message,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (saving)
                Center(heightFactor: 1, child: BaseWidget.buildLoading())
              else
                BaseButton(
                  width: double.infinity,
                  label: label,
                  onPressed: onSubmit,
                  trailingIcon: icon,
                ),
            ],
          ),
        ),
      );

  Future<void> submit<R>(
    Future<R> Function() request,
    void Function(R) onSuccess, {
    bool validate = true,
    String fallback = ProductStrings.saveError,
  }) async {
    if (saving || !products.canManage || !products.hasSession) return;
    if (validate && !(formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final result = await request();
      if (mounted) onSuccess(result);
    } catch (failure) {
      if (mounted) {
        final message = ProductController.messageFor(failure, fallback);
        setState(() => error = message);
        BaseSnackBar.error(context, message);
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}
