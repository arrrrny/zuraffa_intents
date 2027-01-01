import 'package:flutter/services.dart';
import 'package:zuraffa_core/runtime.dart';

import '../domain/intents/intents_port.dart';

AppFailure normalizeIntentsError(Object error, [StackTrace? stackTrace]) {
  if (error is AppFailure) return error;
  if (error is MissingPluginException) {
    return IntentsFailure.unsupportedPlatform('$error');
  }
  if (error is PlatformException) {
    if (error.code == 'channel-error') {
      return IntentsFailure.channelError(
        error.message ?? 'Unable to establish connection on channel.',
      );
    }
    return AppFailure.unexpected(
      code: error.code,
      message: error.message ?? error.code,
    );
  }
  if (error is TypeError || error is FormatException || error is RangeError) {
    return IntentsFailure.malformedPayload('$error');
  }
  return AppFailure.from(error, stackTrace ?? StackTrace.current);
}
