import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:mini_mart_flutter/base/button/base_button.dart';
import 'package:mini_mart_flutter/base/responsive/base_fit_text.dart';
import 'package:mini_mart_flutter/base/widget/base_skeleton.dart';
import 'package:mini_mart_flutter/base/widget/base_snack_bar.dart';
import 'package:mini_mart_flutter/const/base_color.dart';
import 'package:mini_mart_flutter/const/base_text_styles.dart';
import 'package:mini_mart_flutter/const/inventory_strings.dart';
import 'package:mini_mart_flutter/const/product_strings.dart';
import 'package:mini_mart_flutter/core/routes/app_pages.dart';
import 'package:mini_mart_flutter/features/dashboard/view/manager_home_widgets.dart';
import 'package:mini_mart_flutter/features/inventory/model/stock.dart';
import 'package:mini_mart_flutter/features/product/controller/product_controller.dart';
import 'package:mini_mart_flutter/features/product/model/product.dart';
import 'package:mini_mart_flutter/features/product/view/manager_product_ui.dart';
import 'package:mini_mart_flutter/features/product/view/product_scanner_page.dart';
import 'package:mini_mart_flutter/src/string_icon.dart';

void openStandaloneStockDestination(StockDestination destination) {
  Get.until(
    (route) => route.settings.name == AppPages.dashboard || route.isFirst,
  );
  if (destination == StockDestination.overview) return;
  Get.toNamed<void>(
    AppPages.inventory,
    arguments: destination == StockDestination.movements
        ? StockTab.movements
        : StockTab.batches,
  );
}

class BatchMetric extends StatelessWidget {
  const BatchMetric(
    this.label,
    this.value, {
    super.key,
    this.color,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final Color? color;
  final bool emphasize;

  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      Expanded(
        child: Text(
          label,
          style: emphasize
              ? BaseTextStyles.itemTitle
              : BaseTextStyles.body.copyWith(color: BaseColor.tetMuted),
        ),
      ),
      Expanded(
        child: Text(
          value,
          textAlign: TextAlign.end,
          style:
              (emphasize
                      ? BaseTextStyles.sectionTitle
                      : BaseTextStyles.itemTitle)
                  .copyWith(color: color),
        ),
      ),
    ],
  );
}

class StockActionButton extends StatelessWidget {
  const StockActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.appearance = BaseButtonAppearance.stockPrimary,
    this.selected = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final BaseButtonAppearance appearance;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final tab = appearance == BaseButtonAppearance.stockTab;
    return Opacity(
      opacity: onPressed == null ? .55 : 1,
      child: BaseButton.decorated(
        onPressed: onPressed,
        appearance: appearance,
        selected: tab ? selected : null,
        height: tab ? BaseButtonSize.compact : BaseButtonSize.secondary,
        targetHeight: BaseButtonSize.secondary,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: BaseFitText(
          label,
          alignment: Alignment.center,
          style: BaseTextStyles.button.copyWith(
            fontSize: tab ? 13 : 15,
            color: appearance.foreground(selected),
          ),
        ),
      ),
    );
  }
}

class BatchSkeleton extends StatelessWidget {
  const BatchSkeleton({super.key});

  @override
  Widget build(BuildContext context) => ManagerProductCard(
    child: BaseSkeleton(
      placeholder: Column(
        spacing: 14,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BaseSkeleton.block(width: 162, height: 16),
          BaseSkeleton.block(height: 42, radius: 12),
          BaseSkeleton.block(height: 42, radius: 12),
        ],
      ),
      child: const SizedBox(height: 128, width: double.infinity),
    ),
  );
}

class BatchLoadError extends StatelessWidget {
  const BatchLoadError({super.key, required this.message, required this.retry});

  final String message;
  final VoidCallback retry;

  @override
  Widget build(BuildContext context) => ManagerProductCard(
    child: Column(
      spacing: 12,
      children: [
        Text(message, textAlign: TextAlign.center, style: BaseTextStyles.body),
        ManagerSecondaryButton(label: ProductStrings.retry, onPressed: retry),
      ],
    ),
  );
}

class BatchResultPage extends StatelessWidget {
  const BatchResultPage({
    super.key,
    required this.title,
    required this.heading,
    required this.quantity,
    required this.caption,
    required this.details,
  });

  final String title;
  final String heading;
  final String quantity;
  final String caption;
  final List<BatchMetric> details;

  @override
  Widget build(BuildContext context) => PopScope<StockDestination>(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) _leave(context, StockDestination.warehouse);
    },
    child: ManagerProductScaffold(
      title: title,
      stockStyle: true,
      onBack: () => _leave(context, StockDestination.warehouse),
      children: [
        _summary(),
        ManagerProductCard(child: Column(spacing: 12, children: details)),
        StockActionButton(
          label: StockStrings.warehouseAction,
          onPressed: () => _leave(context, StockDestination.warehouse),
        ),
        StockActionButton(
          appearance: BaseButtonAppearance.stockSecondary,
          label: StockStrings.overviewAction,
          onPressed: () => _leave(context, StockDestination.overview),
        ),
      ],
    ),
  );

  void _leave(BuildContext context, StockDestination destination) =>
      Navigator.of(context).pop(destination);

  Widget _summary() => ManagerProductCard(
    child: Column(
      spacing: 15,
      children: [
        Container(
          width: 56,
          height: 56,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: BaseColor.tetCreamSurface,
            border: Border.all(color: BaseColor.tetGoldBorder),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const ManagerSvgIcon(
            StringIcon.icCheckCircle,
            size: 18,
            color: BaseColor.snackSuccessIcon,
          ),
        ),
        Text(
          heading,
          textAlign: TextAlign.center,
          style: BaseTextStyles.screenTitle,
        ),
        Text(
          quantity,
          textAlign: TextAlign.center,
          style: BaseTextStyles.metric.copyWith(
            color: BaseColor.snackSuccessIcon,
          ),
        ),
        Text(
          caption,
          textAlign: TextAlign.center,
          style: BaseTextStyles.caption.copyWith(color: BaseColor.tetMuted),
        ),
      ],
    ),
  );
}

class StockProductTile extends StatelessWidget {
  const StockProductTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.quantity,
    this.low = false,
  });

  final String title;
  final String subtitle;
  final String? quantity;
  final VoidCallback? onTap;
  final bool low;

  @override
  Widget build(BuildContext context) => BaseButton.decorated(
    height: BaseButtonSize.secondary,
    targetHeight: BaseButtonSize.secondary,
    onPressed: onTap,
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      spacing: 10,
      children: [
        _icon(),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              Text(title, style: BaseTextStyles.itemTitle),
              Text(
                subtitle,
                style: BaseTextStyles.caption.copyWith(
                  color: BaseColor.tetMuted,
                ),
              ),
            ],
          ),
        ),
        if (quantity case final value?)
          Text(
            value,
            style: BaseTextStyles.button.copyWith(
              color: low ? BaseColor.tetRedIcon : BaseColor.tetCrimsonText,
            ),
          ),
        const ManagerSvgIcon(
          StringIcon.icChevronRight,
          size: 16,
          color: BaseColor.tetMuted,
        ),
      ],
    ),
  );

  Widget _icon() => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: low ? BaseColor.tetSoftRedBg : BaseColor.tetCreamSurface,
      borderRadius: BorderRadius.circular(12),
    ),
    child: ManagerSvgIcon(
      low ? StringIcon.icPackageLow : StringIcon.icPackage,
      size: 18,
      color: low ? BaseColor.tetRedIcon : BaseColor.tetCrimsonText,
    ),
  );
}

class StockProductPicker extends StatefulWidget {
  const StockProductPicker({
    super.key,
    required this.products,
    required this.onPick,
  });

  final ProductController products;
  final ValueChanged<Product> onPick;

  @override
  State<StockProductPicker> createState() => _StockProductPickerState();
}

class _StockProductPickerState extends State<StockProductPicker> {
  String _query = '';
  bool _scanning = false;

  @override
  Widget build(BuildContext context) => Obx(() {
    final products = widget.products;
    final rows = products.products.where(_matches).toList(growable: false);
    final loading = products.isShowLoading.value;
    final failure = products.loadError.value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        _search(),
        if (loading)
          const BatchSkeleton()
        else if (failure != null)
          BatchLoadError(message: failure, retry: products.load)
        else
          _list(rows),
        ManagerSecondaryButton(
          label: ProductStrings.scan,
          onPressed: _scanning ? null : _scan,
        ),
      ],
    );
  });

  bool _matches(Product product) =>
      product.name.toLowerCase().contains(_query) ||
      product.sku.toLowerCase().contains(_query) ||
      product.units.any((unit) => unit.barcode?.contains(_query) ?? false);

  Widget _search() => TextField(
    onChanged: (query) => setState(() => _query = query.trim().toLowerCase()),
    decoration: InputDecoration(
      hintText: ProductStrings.searchImportProduct,
      prefixIcon: const Align(
        widthFactor: 1,
        heightFactor: 1,
        child: ManagerSvgIcon(
          StringIcon.icSearch,
          size: 18,
          color: BaseColor.tetMuted,
        ),
      ),
      filled: true,
      fillColor: BaseColor.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BaseColor.tetGoldBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: BaseColor.tetGoldBorder),
      ),
    ),
  );

  Widget _list(List<Product> rows) => ManagerProductCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        const Text(
          ProductStrings.activeImportProducts,
          style: BaseTextStyles.sectionTitle,
        ),
        if (rows.isEmpty)
          const Text(ProductStrings.empty, style: BaseTextStyles.body),
        for (final (index, product) in rows.indexed) ...[
          if (index > 0)
            const Divider(height: 1, color: BaseColor.tetGoldBorder),
          StockProductTile(
            title: product.name,
            subtitle:
                '${product.sku} · ${ProductStrings.importUnits(product.units.length)}',
            quantity: product.availableBaseQty == null
                ? null
                : '${product.availableBaseQty} ${product.baseUnit}',
            low: product.hasLowStock,
            onTap: () => widget.onPick(product),
          ),
        ],
      ],
    ),
  );

  Future<void> _scan() async {
    if (!ProductScannerPage.supported) {
      BaseSnackBar.info(context, ProductStrings.scanError);
      return;
    }
    setState(() => _scanning = true);
    try {
      final code = await Navigator.of(context).push<String>(
        MaterialPageRoute(builder: (_) => const ProductScannerPage()),
      );
      if (!mounted || code == null) return;
      final product = await widget.products.lookup(code);
      if (mounted) widget.onPick(product);
    } catch (error) {
      if (mounted) {
        BaseSnackBar.error(
          context,
          ProductController.messageFor(error, ProductStrings.scanError),
        );
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }
}
