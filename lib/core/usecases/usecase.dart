import 'package:dartz/dartz.dart';

import '../error/failures.dart';

/// A single business operation. Use cases are independent of Flutter and
/// Appwrite and return a consistent [Either] result.
abstract class UseCase<T, Params> {
  Future<Either<Failure, T>> call(Params params);
}

class NoParams {
  const NoParams();
}
