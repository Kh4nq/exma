import 'package:flutter/material.dart';

enum ViewState { success, loading, empty, error, uncertain }

class AsyncStateView extends StatelessWidget {
  final ViewState state;
  final Widget child;
  final bool isOffline;
  final VoidCallback? onRetry;
  const AsyncStateView(
      {super.key,
      required this.state,
      required this.child,
      this.isOffline = false,
      this.onRetry});
  @override
  Widget build(BuildContext context) => Column(children: [
        if (isOffline) const Text('Ngoại tuyến — dữ liệu lưu có thể đã cũ'),
        switch (state) {
          ViewState.success => child,
          ViewState.loading => const CircularProgressIndicator(),
          ViewState.empty => const Text('Chưa có hóa đơn'),
          ViewState.error => Column(children: [
              const Text('Không tải được dữ liệu'),
              if (onRetry != null)
                TextButton(onPressed: onRetry, child: const Text('Thử lại'))
            ]),
          ViewState.uncertain => Column(children: [
              const Text(
                  'Chưa rõ kết quả. Kiểm tra trạng thái trước khi thử lại.'),
              if (onRetry != null)
                TextButton(
                    onPressed: onRetry,
                    child: const Text('Kiểm tra trạng thái'))
            ]),
        },
      ]);
}
