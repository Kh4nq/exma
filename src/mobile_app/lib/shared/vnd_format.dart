String formatVnd(int amount) {
  final digits = amount.abs().toString();
  final formatted = digits.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.');
  return '${amount < 0 ? '-' : ''}$formatted đ';
}
