import 'package:equatable/equatable.dart';

import '../../core/api_exception.dart';

enum LoadStatus { idle, loading, success, failure }

/// One shape for every screen: what we have, whether it is still loading, and
/// why it failed. Screens never see a bare null and never show a blank page.
class LoadState<T> extends Equatable {
  const LoadState({
    this.status = LoadStatus.idle,
    this.data,
    this.error,
    this.isEmpty = false,
  });

  const LoadState.loading() : this(status: LoadStatus.loading);

  final LoadStatus status;
  final T? data;
  final ApiException? error;

  /// True when the request succeeded but there is nothing to show, which is a
  /// different screen from "still loading" and from "failed".
  final bool isEmpty;

  bool get isLoading => status == LoadStatus.loading;
  bool get isFailure => status == LoadStatus.failure;
  bool get isSuccess => status == LoadStatus.success;

  LoadState<T> loading() => LoadState<T>(status: LoadStatus.loading, data: data);

  LoadState<T> success(T value, {bool isEmpty = false}) =>
      LoadState<T>(status: LoadStatus.success, data: value, isEmpty: isEmpty);

  LoadState<T> failure(ApiException exception) =>
      LoadState<T>(status: LoadStatus.failure, data: data, error: exception);

  @override
  List<Object?> get props => [status, data, error, isEmpty];
}
