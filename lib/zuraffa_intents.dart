/// zuraffa_intents — the inter-app share seam for the Zuraffa
/// ecosystem, in both directions.
///
/// A pure-Dart reimplementation of the `zikzak_share_handler` plugin
/// contract: receive shared text/media (a boot-time initial share plus a
/// live stream while the app runs) and record sent messages so the share
/// menu can suggest conversations. Any delivery driver — the native
/// plugin side on a device, the in-memory adapter in tests — implements
/// [ShareIntentPort] behind one facade. The outbound side shares text
/// and files to other apps through [ShareSenderPort] behind the same
/// facade, keeping `share_plus` an internal implementation detail of
/// this package (spec 1205).
///
/// ```dart
/// final intents = ShareIntentService();
/// final context = ZfaContext.root();
/// final boot = await intents.getInitialSharedMedia(context);
/// if (boot.valueOrNull != null) {
///   await intents.resetInitialSharedMedia(context);
/// }
/// intents.sharedMediaStream.listen(handleShare);
/// final sent = await intents.shareText(
///     text: 'go.zuzu.dev/scan/abc',
///     subject: 'Scan result',
///     context: context);
/// ```
library;

export 'src/application/intents_use_cases.dart';
export 'src/application/share_deep_link_ingress.dart';
export 'src/data/intents/in_memory_share_intent_adapter.dart';
export 'src/data/outbound/in_memory_share_sender_adapter.dart';
export 'src/domain/entities/enums/shared_attachment_type.dart';
export 'src/domain/commands/share_command.dart';
export 'src/domain/entities/shared_attachment/shared_attachment.dart';
export 'src/domain/entities/shared_media/shared_media.dart';
export 'src/domain/intents/intents_port.dart';
export 'src/domain/intents/share_intent_port.dart';
export 'src/domain/outbound/share_sender_port.dart';
export 'src/module/intents_module.dart';
export 'src/platform/method_channel/method_channel_share_intent_port.dart';
export 'src/platform/share_plus/share_plus_share_sender_port.dart';
export 'src/platform/wire/share_intents_wire.dart';
export 'src/platform/zuraffa_intents_platform.dart';
export 'src/projection/share_ui_projection.dart';
export 'src/share_intent_service.dart';
