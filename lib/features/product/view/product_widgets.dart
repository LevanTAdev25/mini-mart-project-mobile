import 'package:mini_mart_flutter/base/widget/base_details.dart';
import 'package:mini_mart_flutter/features/product/model/product_input.dart';
import 'package:flutter/material.dart';
import 'package:mini_mart_flutter/base/appbar/base_app_bar.dart';
import 'package:mini_mart_flutter/base/button/base_primary_button.dart';
import 'package:mini_mart_flutter/base/form/base_text_form_field.dart';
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
  });

  final String title;
  final Widget body;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => BaseWidget(
    appBar: BaseAppBar.section(title: title),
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
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: text.labelSmall?.copyWith(
            color: BaseColor.primary,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          title,
          style: text.headlineSmall?.copyWith(
            color: BaseColor.ink,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: BaseSpacing.space4),
        Text(subtitle, style: text.bodySmall?.copyWith(color: BaseColor.muted)),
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
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stack =
          constraints.maxWidth < 270 ||
          MediaQuery.textScalerOf(context).scale(12) > 17;
      if (stack) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: BaseSpacing.space12,
          children: children,
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: BaseSpacing.space12,
        children: [for (final child in children) Expanded(child: child)],
      );
    },
  );
}

class ProductSection extends StatelessWidget {
  const ProductSection({super.key, required this.title, this.trailing});

  final String title;
  final String? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      if (trailing case final label?)
        Text(
          label,
          style: const TextStyle(
            color: BaseColor.primary,
            fontWeight: FontWeight.w700,
          ),
        ),
    ],
  );
}

Widget _restoreContent(Product product, String hint) => Column(
  mainAxisSize: MainAxisSize.min,
  spacing: BaseSpacing.space16,
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    BaseIdentity(
      title: product.name,
      subtitle: '${ProductStrings.sku} · ${product.sku}',
      tint: BaseColor.lavender,
      icon: Icons.restore_rounded,
    ),
    Text(hint, style: const TextStyle(color: BaseColor.muted)),
  ],
);

Future<bool> confirmRestore(
  BuildContext context,
  Product product, {
  bool duplicate = false,
}) async {
  final hint = duplicate
      ? ProductStrings.duplicateHint
      : ProductStrings.restoreHint;
  return await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          backgroundColor: BaseColor.surface,
          insetPadding: BaseSpacing.employeeAccountBody,
          scrollable: true,
          title: Text(
            duplicate ? ProductStrings.duplicate : ProductStrings.restore,
          ),
          content: _restoreContent(product, hint),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text(ProductStrings.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text(ProductStrings.restore),
            ),
          ],
        ),
      ) ??
      false;
}

void showProductMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
      ),
    );
}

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
  }) => PopScope(
    canPop: !saving,
    child: ProductLayout(
      title: title,
      footer: showFooter
          ? _footer(action, canSave ? onSubmit : null, actionIcon)
          : null,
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
                BasePrimaryButton(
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
        setState(() => error = ProductController.messageFor(failure, fallback));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }
}
