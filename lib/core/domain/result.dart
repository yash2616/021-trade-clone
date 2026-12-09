/// The outcome of an operation that can fail in an expected way.
///
/// Repositories return a [Result] instead of throwing, so callers handle
/// every outcome with an exhaustive `switch` and cannot forget the failure
/// path. Unexpected errors (bugs) still throw.
sealed class Result<T, F> {
  const Result();
}

final class Ok<T, F> extends Result<T, F> {
  const Ok(this.value);
  final T value;
}

final class Err<T, F> extends Result<T, F> {
  const Err(this.failure);
  final F failure;
}
