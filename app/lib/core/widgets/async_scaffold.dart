import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'async_body.dart';
import 'no_connection_view.dart';
import 'screen_scaffold.dart';

/// Joins two async values. Loading until both have data, an error if either
/// fails.
AsyncValue<(A, B)> zip2<A, B>(AsyncValue<A> a, AsyncValue<B> b) {
  if (a.hasError) {
    return AsyncValue.error(a.error!, a.stackTrace ?? StackTrace.empty);
  }
  if (b.hasError) {
    return AsyncValue.error(b.error!, b.stackTrace ?? StackTrace.empty);
  }
  if (a.hasValue && b.hasValue) {
    return AsyncValue.data((a.requireValue, b.requireValue));
  }
  return const AsyncValue.loading();
}

/// Joins three async values.
AsyncValue<(A, B, C)> zip3<A, B, C>(
  AsyncValue<A> a,
  AsyncValue<B> b,
  AsyncValue<C> c,
) {
  return zip2(zip2(a, b), c).whenData((v) => (v.$1.$1, v.$1.$2, v.$2));
}

/// Joins four async values.
AsyncValue<(A, B, C, D)> zip4<A, B, C, D>(
  AsyncValue<A> a,
  AsyncValue<B> b,
  AsyncValue<C> c,
  AsyncValue<D> d,
) {
  return zip2(
    zip3(a, b, c),
    d,
  ).whenData((v) => (v.$1.$1, v.$1.$2, v.$1.$3, v.$2));
}

/// A whole screen that waits for [value]. While it loads, the screen keeps its
/// title and shows a skeleton. If it fails, it shows "No connection".
class AsyncScaffold<T> extends StatelessWidget {
  const AsyncScaffold({
    required this.value,
    required this.builder,
    this.title,
    this.header,
    this.close = false,
    this.onRetry,
    this.skeleton,
    super.key,
  });

  /// Shown instead of the generic list skeleton while loading.
  final Widget? skeleton;
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final String? title;
  final Widget? header;
  final bool close;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: builder,
      loading: () => ScreenScaffold(
        title: title,
        header: header,
        close: close,
        children: [skeleton ?? const SkeletonList()],
      ),
      error: (error, stackTrace) => ScreenScaffold(
        title: title,
        header: header,
        close: close,
        children: [NoConnectionView(onRetry: onRetry ?? () {})],
      ),
    );
  }
}
