import 'package:app/core/errors/failures.dart';

sealed class Result<T> {
  const Result();

  R when<R>({
    required R Function(T value) success,
    required R Function(Failure failure) failure,
  }) {
    final self = this;
    if (self is Success<T>) {
      return success(self.value);
    }
    return failure((self as ResultFailure<T>).error);
  }
}

class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;
}

class ResultFailure<T> extends Result<T> {
  const ResultFailure(this.error);

  final Failure error;
}

