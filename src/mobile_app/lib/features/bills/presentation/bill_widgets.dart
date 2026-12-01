import 'package:flutter/material.dart';
import '../../../app/theme.dart';
import '../domain/bill_repository.dart';
import '../../../shared/vnd_format.dart';
export '../../../shared/vnd_format.dart';

String scopeLabel(String scope) =>
    {
      'PERSONAL': 'Cá nhân',
      'DIRECT': 'Chia trực tiếp',
      'GROUP': 'Nhóm'
    }[scope] ??
    scope;
String statusLabel(BillStatus s) => {
      BillStatus.draft: 'Bản nháp',
      BillStatus.confirmed: 'Đã xác nhận',
      BillStatus.trashed: 'Thùng rác',
      BillStatus.cancelled: 'Đã hủy'
    }[s]!;
String categoryLabel(ItemCategory c) => {
      ItemCategory.foodDrink: 'Ăn uống',
      ItemCategory.groceries: 'Đi chợ',
      ItemCategory.transport: 'Di chuyển',
      ItemCategory.utilities: 'Sinh hoạt',
      ItemCategory.entertainment: 'Giải trí',
      ItemCategory.shopping: 'Mua sắm',
      ItemCategory.health: 'Sức khỏe',
      ItemCategory.travel: 'Du lịch',
      ItemCategory.uncategorized: 'Chưa phân loại'
    }[c]!;

class BillPage extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final Widget? bottom;
  final List<Widget>? actions;
  const BillPage(
      {super.key,
      required this.title,
      required this.children,
      this.bottom,
      this.actions});
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: Text(title), actions: actions),
      body: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: children))),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              child:
                  Padding(padding: const EdgeInsets.all(16), child: bottom)));
}

Widget billCard(Widget child) =>
    Card(child: Padding(padding: const EdgeInsets.all(18), child: child));
Widget amountRow(String label, int amount) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
    child: Row(children: [
      Expanded(child: Text(label)),
      Text(formatVnd(amount),
          style: const TextStyle(fontWeight: FontWeight.w700))
    ]));

/// Segmented pill toggle `[ Kho hóa đơn | Thùng rác ]` matching Figma (`UI-48`, `UI-70`).
class VaultSegmentedToggle extends StatelessWidget {
  final bool isTrashSelected;
  final VoidCallback? onSelectVault;
  final VoidCallback? onSelectTrash;

  const VaultSegmentedToggle({
    super.key,
    required this.isTrashSelected,
    required this.onSelectVault,
    required this.onSelectTrash,
  });

  @override
  Widget build(BuildContext context) {
    Widget buildTab({
      required Key tabKey,
      required String label,
      required bool active,
      required VoidCallback? onTap,
    }) {
      return Expanded(
        child: GestureDetector(
          key: tabKey,
          behavior: HitTestBehavior.opaque,
          onTap: active ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              boxShadow: active
                  ? const [
                      BoxShadow(
                        color: Color(0x12000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ]
                  : null,
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color: ExmaColors.pastelInk,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ExmaColors.mutedBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: [
          buildTab(
            tabKey: const Key('segment-vault-tab'),
            label: 'Kho hóa đơn',
            active: !isTrashSelected,
            onTap: onSelectVault,
          ),
          buildTab(
            tabKey: const Key('segment-trash-tab'),
            label: 'Thùng rác',
            active: isTrashSelected,
            onTap: onSelectTrash,
          ),
        ],
      ),
    );
  }
}
