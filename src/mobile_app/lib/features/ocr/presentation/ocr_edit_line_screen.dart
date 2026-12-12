import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../smart_ai/corrections/correction_hints.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../../smart_ai/corrections/correction_memory.dart';
import '../domain/ocr_contracts.dart';

class OcrEditLineScreen extends StatefulWidget {
  final ParsedReceiptItem item;
  const OcrEditLineScreen({super.key, required this.item, this.memoryScope});
  final CorrectionScope? memoryScope;
  @override
  State<OcrEditLineScreen> createState() => _OcrEditLineScreenState();
}

class _OcrEditLineScreenState extends State<OcrEditLineScreen> {
  late final TextEditingController name, price, quantity, unit;
  late ItemCategory category;

  @override
  void initState() {
    super.initState();
    final i = widget.item;
    name = TextEditingController(text: i.name ?? '');
    price = TextEditingController(text: i.unitPriceVnd?.toString() ?? '');
    quantity = TextEditingController(text: i.quantity ?? '');
    unit = TextEditingController(text: i.unit);
    category = ItemCategory.fromJson(i.suggestedCategoryCode);
  }

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    quantity.dispose();
    unit.dispose();
    super.dispose();
  }

  int? get _parsedUnitPrice => parseVndInput(price.text);

  BillItemInput? get value {
    try {
      final parsedPrice = _parsedUnitPrice;
      if (parsedPrice == null || parsedPrice > 1000000000000) return null;
      return BillItemInput(
        name: name.text,
        unit: unit.text,
        unitPriceVnd: parsedPrice,
        quantity: ExactQuantity.parse(normalizeDecimalInput(quantity.text)),
        categoryCode: category,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = value;
    final parsedPrice = _parsedUnitPrice;

    Widget field(
      String key,
      String label,
      TextEditingController controller, {
      TextInputType? keyboard,
      String? helperText,
    }) =>
        ExmaFieldCard(
          child: TextField(
            key: Key(key),
            controller: controller,
            keyboardType: keyboard,
            decoration: exmaEmbeddedDecoration(
              labelText: label,
              helperText: helperText,
            ),
            onChanged: (_) => setState(() {}),
          ),
        );

    return BillPage(
      title: 'Sửa dòng OCR',
      children: [
        ExmaCalloutCard(
          accentBar: true,
          child: Text(
            'Đối chiếu với ảnh gốc: ${widget.item.rawLine}',
            style: const TextStyle(color: ExmaColors.pastelInk),
          ),
        ),
        const SizedBox(height: 6),
        field('ocr-name', 'Tên món', name),
        if (widget.memoryScope != null)
          CorrectionHints(
            scope: widget.memoryScope!,
            name: name.text,
            category: category,
            onName: (v) => setState(() => name.text = v),
            onCategory: (v) => setState(() => category = v),
          ),
        field(
          'ocr-price',
          'Đơn giá (VND nguyên)',
          price,
          keyboard: TextInputType.number,
          helperText: parsedPrice != null
              ? 'Hiển thị: ${formatVnd(parsedPrice)}'
              : null,
        ),
        field(
          'ocr-quantity',
          'Số lượng',
          quantity,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
        ),
        field('ocr-unit', 'Đơn vị', unit),
        ExmaFieldCard(
          child: DropdownButtonFormField<ItemCategory>(
            key: ValueKey(category),
            initialValue: category,
            isExpanded: true,
            decoration: exmaEmbeddedDecoration(labelText: 'Phân loại'),
            items: [
              for (final c in ItemCategory.values)
                DropdownMenuItem(value: c, child: Text(categoryLabel(c))),
            ],
            onChanged: (v) => setState(() => category = v!),
          ),
        ),
        if (item == null)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Text(
              'Cần kiểm tra: điền đủ tên, đơn vị, giá nguyên từ 0 đến 1.000.000.000.000 đ và số lượng dương tối đa 4 số lẻ. Thành tiền phải nguyên VND.',
              style: TextStyle(color: ExmaColors.dangerInk),
            ),
          ),
        if (item != null)
          ExmaCalloutCard(
            child: Column(
              children: [
                Text(
                  '${item.quantity} × ${formatVnd(item.unitPriceVnd)} = ${formatVnd(item.lineTotalVnd)}',
                ),
                amountRow('Thành tiền', item.lineTotalVnd),
              ],
            ),
          ),
      ],
      bottom: FilledButton(
        key: const Key('ocr-save-line'),
        onPressed: item == null
            ? null
            : () {
                final latest = value;
                if (latest != null) Navigator.pop(context, latest);
              },
        child: const Text('Lưu dòng đã kiểm tra'),
      ),
    );
  }
}
