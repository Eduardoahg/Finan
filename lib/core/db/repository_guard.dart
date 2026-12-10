import '../logging/app_logger.dart';
import '../result/result.dart';

/// Runs a storage operation, converting unexpected exceptions into a
/// generic [StorageFailure] without leaking details to the UI.
Future<Result<T>> guardStorage<T>(String operation, Future<Result<T>> Function() body) async {
  try {
    return await body();
  } on Object catch (error, stackTrace) {
    AppLogger.error('Storage operation failed: $operation', error, stackTrace);
    return const Err(StorageFailure());
  }
}
