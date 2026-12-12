import 'api_exception.dart';
import 'result.dart';

Future<Result<T>> guard<T>(Future<T> Function() call) async {
  try {
    return Ok(await call());
  } on ApiException catch (error) {
    return Err(error.failure);
  }
}
