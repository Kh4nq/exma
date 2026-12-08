import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../../bills/domain/bill_repository.dart';
import '../../bills/presentation/bill_widgets.dart';
import '../domain/ocr_contracts.dart';

class OcrEditLineScreen extends StatefulWidget {
  final ParsedReceiptItem item;
  const OcrEditLineScreen({super.key, required this.item});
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

  int? get _parsedUnitPrice {
    final trimmed = price.text.trim();
    if (!RegExp(r'^\d+$').hasMatch(trimmed)) return null;
    return int.tryParse(trimmed);
  }

  BillItemInput? get value {
    try {
      final pRaw = price.text.trim();
      if (!RegExp(r'^\d+$').hasMatch(pRaw)) return null;
      return BillItemInput(
        name: name.text,
        unit: unit.text,
        unitPriceVnd: int.parse(pRaw),
        quantity: ExactQuantity.parse(quantity.text.trim()),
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
        field(
          'ocr-price',
          'Đơn giá (VND nguyên)',
          price,
          keyboard: const TextInputType.numberWithOptions(signed: true),
          helperText:
              parsedPrice != null ? 'Hiển thị: ${formatVnd(parsedPrice)}' : null,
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
              'Cần kiểm tra: điền đủ tên, đơn vị, giá nguyên không âm và số lượng dương tối đa 4 số lẻ. Thành tiền phải nguyên VND.',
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
        onPressed: item == null ? null : () => Navigator.pop(context, item),
        child: const Text('Lưu dòng đã kiểm tra'),
      ),
    );
  }
}
