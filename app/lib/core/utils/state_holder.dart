import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds one value of screen state, such as the text in a field or the
/// selected chip. Create a provider with
/// `NotifierProvider<StateHolder<T>, T>(() => StateHolder(initial))`.
class StateHolder<T> extends Notifier<T> {
  StateHolder(this._initial);

  final T _initial;

  @override
  T build() => _initial;

  void set(T value) => state = value;

  void update(T Function(T current) change) => state = change(state);
}

/// Shorthand for the provider type of a [StateHolder].
typedef HolderProvider<T> = NotifierProvider<StateHolder<T>, T>;

/// Creates a [StateHolder] provider with an initial value.
HolderProvider<T> holder<T>(T initial) =>
    NotifierProvider<StateHolder<T>, T>(() => StateHolder<T>(initial));
