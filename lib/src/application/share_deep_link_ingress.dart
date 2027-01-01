import 'package:zuraffa_core/runtime.dart';

import '../domain/entities/shared_media/shared_media.dart';
import '../domain/intents/intents_port.dart';

/// Resolves the deep link one shared payload carries, or null when the share
/// is not a deep link (plain text, an image-only share, a file drop, …).
typedef ShareDeepLinkResolver = Uri? Function(SharedMedia media);

/// The default [ShareDeepLinkResolver]: the share's text content when it is
/// an absolute URI with a scheme (`https://…`, `myapp://…`), else null.
///
/// A share's text is the only field a deep link can ride: attachments are
/// local paths and the remaining fields are presentation metadata.
Uri? defaultShareDeepLinkResolver(SharedMedia media) {
  final content = media.content?.trim();
  if (content == null || content.isEmpty) return null;
  final uri = Uri.tryParse(content);
  if (uri == null || !uri.hasScheme) return null;
  return uri;
}

/// The cold-start OS share/deep-link ingress (zuraffa_core#346).
///
/// On a cold start the OS hands the app a share before any in-app route
/// exists. This seam reads that boot-time share once, hands the deep link it
/// carries to the host's [ZfaNavigationPort.openDeepLink] (which resolves the
/// URL to a named location and publishes the route state), and clears the
/// share so it is not handled twice.
///
/// A share that is not a deep link is left in place for the app to handle:
/// the ingress only consumes what it routed. A navigation refusal keeps the
/// share too, so a transient router failure does not lose the link.
final class ShareDeepLinkIngress {
  ShareDeepLinkIngress({
    required this.intents,
    required this.navigation,
    this.resolve = defaultShareDeepLinkResolver,
  });

  /// The typed intents port the boot-time share is read from.
  final IntentsPort intents;

  /// The host router the deep link is opened on.
  final ZfaNavigationPort navigation;

  /// How a shared payload becomes a deep link (defaults to the text content
  /// when it is an absolute URI).
  final ShareDeepLinkResolver resolve;

  /// The last reset failure that followed a successful routing, if any.
  /// App-side telemetry reads it; a non-null value means the share is still
  /// buffered natively.
  AppFailure? lastResetFailure;

  /// Routes the cold-start share, if it carries a deep link.
  ///
  /// Answers the media that was routed (or left in place), null when there was
  /// no boot-time share, and the typed [AppFailure] when the read, the
  /// resolver, the navigation failed. A reset failure that follows a
  /// successful routing is reported on [lastResetFailure], never as an
  /// [Err]: the link was already routed, so surfacing an error invites a
  /// retry that navigates it twice.
  Future<Result<SharedMedia?, AppFailure>> handleColdStart(
    ZfaContext context,
  ) async {
    lastResetFailure = null;
    final read = await intents.getInitialSharedMedia(context);
    final media = read.valueOrNull;
    if (read.isErr || media == null) return read;

    Uri? uri;
    try {
      uri = resolve(media);
    } catch (error, stackTrace) {
      return Err<SharedMedia?, AppFailure>(AppFailure.from(error, stackTrace));
    }
    if (uri == null) return read;

    final opened = await navigation.openDeepLink(uri, context: context);
    if (opened case Err<void, AppFailure>(:final failure)) {
      return Err<SharedMedia?, AppFailure>(failure);
    }

    final reset = await intents.resetInitialSharedMedia(context);
    if (reset case Err<void, AppFailure>(:final failure)) {
      lastResetFailure = failure;
    }
    return Ok<SharedMedia?, AppFailure>(media);
  }
}
