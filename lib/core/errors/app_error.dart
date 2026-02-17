/// Base error type for all LOVE Court domain errors.
sealed class AppError implements Exception {
  const AppError(this.message);

  final String message;

  @override
  String toString() => '$runtimeType: $message';
}

/// Thrown when the PreParser fails to analyze input.
class PreParserError extends AppError {
  const PreParserError(super.message);
}

/// Thrown when the ConflictEngine encounters invalid signals.
class ConflictEngineError extends AppError {
  const ConflictEngineError(super.message);
}

/// Thrown when the Judge layer fails to generate output.
class JudgeError extends AppError {
  const JudgeError(super.message);
}

/// Thrown when tone policy validation fails on generated output.
class TonePolicyViolation extends AppError {
  const TonePolicyViolation(super.message);
}
