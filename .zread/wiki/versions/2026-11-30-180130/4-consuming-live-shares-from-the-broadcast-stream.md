The share sheet does not only fire at launch. When your app is already on screen and the user shares text, an image, or a conversation into it from another app, the payload arrives on **`sharedMediaStream`** — a broadcast stream that every listener sees. This page is the practical, beginner-level guide to that path: how to subscribe, how to keep the subscription alive, what an event actually contains, and how to exercise the whole flow on your laptop without an OS share sheet. The complementary cold-start path — the boot-time share you read with `getInitialSharedMedia()` — is covered in [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset); this page assumes the app is already running.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L20-L33), [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L35-L39)

## The Mental Model: One Stream, Three Guarantees

Everything on this page follows from three properties that the plugin guarantees and tests pin down. **Broadcast** means the stream is not a queue: two listeners both receive the same share, and neither steals it from the other. **No replay** means the stream has no memory — a share emitted before you subscribed is gone, and a share emitted while you have no listener at all is dropped rather than buffered. **Lazy singleton** means repeated reads of `sharedMediaStream` hand back the *identical* stream object, so a listener attached in one widget and a listener attached in another are watching the same broadcast.

```mermaid
flowchart LR
    A["Other app<br/>share sheet"] --> B["Native plugin<br/>Kotlin / Swift"]
    B -->|"EventSink.success(media.toMap())"| C["EventChannel<br/>dev.zuraffa.zuraffa_intents/sharedMediaStream"]
    C --> D["MethodChannelShareIntentPort<br/>_sharedMediaStream ??="]
    D --> E["ShareIntentService<br/>sharedMediaStream getter"]
    E --> F["Your listener<br/>stream.listen(handleShare)"]
```

| Guarantee | What you observe in your app | Where it is specified |
| --- | --- | --- |
| **Broadcast** | every current listener receives every share emitted after it subscribed | spec 001 FR-008, acceptance scenario 1 |
| **No replay** | a late subscriber receives nothing for earlier shares; nothing is buffered while you have no listener | spec 001 FR-008, acceptance scenario 2 |
| **Lazy singleton** | `service.sharedMediaStream` returns the same instance every time | spec 001 FR-008, spec 002 AC-5 |

Sources: [spec.md](specs/001-intents-port/spec.md#L95-L133), [spec.md](specs/001-intents-port/spec.md#L201-L206), [a5_test.dart](test/tdd/002-publishable-plugin/a5_test.dart#L13-L77)

## Step 1 — Get a Service Instance

The stream lives on the port behind the facade, so the constructor you pick decides which stream you get. On a device you want the platform driver; in tests and previews you want the pure-Dart adapter, which exposes a producer-side `emit()` you can call yourself.

```dart
import 'package:zuraffa_intents/zuraffa_intents.dart';

// Real device: the method-channel driver, backed by the native plugins.
final intents = ShareIntentService.platform();

// Tests / demo mode: the pure-Dart adapter, driven by emit().
final memory = ShareIntentService();
```

| Constructor | Inbound port | Use it when |
| --- | --- | --- |
| `ShareIntentService.platform()` | `MethodChannelShareIntentPort` | your app runs on Android, iOS, or macOS |
| `ShareIntentService()` | `InMemoryShareIntentAdapter` | unit tests, widget tests, the example app's demo switch |
| `registerShareIntentDependencies(getIt)` then `getIt<ShareIntentService>()` | `MethodChannelShareIntentPort`, lazy singleton | you prefer dependency injection in `main()` |

The dependency-injection route matters more for the stream than for any other operation, because the stream is a singleton *per port instance*: resolve the service twice from the same `GetIt` and you get the same port and the same stream, but construct a second `MethodChannelShareIntentPort` by hand and it owns a different stream with its own native subscription.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L134-L150), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L618-L630)

## Step 2 — Subscribe Early, in `initState`

Subscribe as soon as your state object exists, because of the no-replay rule: the native side only starts pushing events once the Dart side has a live subscription, and anything shared before that moment is not recoverable from the stream. The canonical shape is a `StreamSubscription<SharedMedia>` field, assigned in `initState`, with an `onError` handler so a transport failure becomes a visible message instead of an uncaught async error.

```dart
class _MyPageState extends State<MyPage> {
  StreamSubscription<SharedMedia>? _subscription;

  @override
  void initState() {
    super.initState();
    _subscription = intents.sharedMediaStream.listen(
      (media) => handleShare(media),          // onData
      onError: (Object error) {               // transport failure
        setState(() => _error = error.toString());
      },
    );
  }

  @override
  void dispose() {
    _subscription?.cancel();                  // release the native sink
    super.dispose();
  }
}
```

| `listen` parameter | What it receives | When it fires |
| --- | --- | --- |
| `onData` (positional) | one decoded `SharedMedia` | for every share emitted after this subscription attached |
| `onError` | the error object, verbatim | if the event channel reports a failure (for example the channel is torn down) |
| `onCancelOnError` (default `false`) | — | leave it `false` unless you deliberately want the subscription to die on the first error |

Sources: [main.dart](example/lib/main.dart#L81-L96), [main.dart](example/lib/main.dart#L163-L171), [README.md](README.md#L49-L62)

## Step 3 — Cancel in `dispose`, and Know What Cancellation Costs

Cancelling is not just tidiness. The Dart subscription is what keeps the native `eventSink` alive: the Kotlin plugin sets it in `onListen` and clears it in `onCancel`, and both Swift plugins do the same. So the moment your last listener cancels, the native side has nowhere to push, and the next share is dropped on the floor.

| | Forget to cancel | Cancel in `dispose` |
| --- | --- | --- |
| after the widget is gone | your callback still runs and may touch a disposed `setState` | the native sink is released cleanly |
| the next share | still delivered, into dead code | dropped — the stream never buffers |
| hot restart / re-entry | duplicate handlers can accumulate | exactly one handler per live subscription |

```dart
// Before: the subscription outlives the widget.
_subscription = intents.sharedMediaStream.listen(handleShare);

// After: the subscription dies with the widget.
@override
void dispose() {
  _subscription?.cancel();
  super.dispose();
}
```

Sources: [main.dart](example/lib/main.dart#L88-L96), [main.dart](example/lib/main.dart#L163-L171), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L86-L92), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L31-L41)

## Step 4 — Read the Event Payload

Each event is a `SharedMedia` — the same nine-field entity the boot-time read returns, so your `handleShare` function can serve both paths unchanged. In practice a live share usually populates only a couple of fields, and everything else is `null`; the entity is immutable, so treat it as a value and use `copyWith` if you need a variant.

| Field | Type | What it carries in a live share |
| --- | --- | --- |
| `content` | `String?` | the shared text, or a URL as text |
| `attachments` | `List<SharedAttachment>?` | files/images/videos with a device `path` and a `type` |
| `subject` | `String?` | the share sheet's subject line, when provided |
| `conversationIdentifier` | `String?` | the conversation the content was shared into |
| `speakableGroupName` | `String?` | the recipient's display name |
| `serviceName`, `senderIdentifier`, `imageFilePath` | `String?` | iOS-only sender metadata |
| `recipientIdentifiers` | `List<String?>?` | iOS-only recipient ids (nullable elements are part of the shape) |

Sources: [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L8-L42), [spec.md](specs/001-intents-port/spec.md#L170-L180), [main.dart](example/lib/main.dart#L322-L332)

## What Happens Under the Hood

The facade getter is a pure pass-through — it returns the port's stream object, not a wrapper — and the port builds that object once with the `??=` idiom, which is the Dart spelling of the original plugin's `_sharedMediaStream ??=` contract. Underneath sits an `EventChannel` whose `receiveBroadcastStream()` supplies the broadcast semantics, and a `map` step that runs every event through `decodeSharedMedia` before your callback ever sees it.

```mermaid
sequenceDiagram
    participant Other as Other app
    participant Native as Native plugin
    participant Port as MethodChannelShareIntentPort
    participant You as Your listener
    Other->>Native: share intent / open URL
    Native->>Native: media.toMap()
    Native->>Port: EventSink.success(map)
    Port->>Port: decodeSharedMedia(event)
    Port->>You: SharedMedia (broadcast to all listeners)
    Note over Native,You: no listener ⇒ eventSink nil ⇒ event dropped
```

| Layer | Responsibility | Where |
| --- | --- | --- |
| `ShareIntentService.sharedMediaStream` | re-exposes the port's stream instance identically | `share_intent_service.dart` |
| `MethodChannelShareIntentPort.sharedMediaStream` | lazy-singleton `EventChannel` + decode map | `method_channel_share_intent_port.dart` |
| `decodeSharedMedia` | nine-key wire map → `SharedMedia`, attachment paths decoded | `share_intents_wire.dart` |
| Native plugins | push `EventSink.success(media.toMap())` on the shared channel literal | Kotlin / Swift plugins |

Two details save beginners real debugging time. First, attachment paths are percent-encoded on iOS and macOS and are run through `Uri.decodeFull` for you, so never decode them a second time — the predicate is evaluated per event, and the full rules are in [The Apple Path Decoding Quirk and the kIsWeb Short-Circuit](18-the-apple-path-decoding-quirk-and-the-kisweb-short-circuit). Second, a custom `BinaryMessenger` passed to the port routes the pigeon `BasicMessageChannel`s but *not* the `EventChannel`, which always rides the default messenger in this Flutter SDK.

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L86-L89), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L19-L24), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L112), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L19-L22), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L78-L107)

## Try It Without a Share Sheet

The in-memory adapter plays the producer role the OS plays on a device: `emit(media)` pushes a live share to every current listener, and its stream is the same broadcast, no-replay, lazy-singleton contract. That makes it the fastest way to see the whole path work in a unit test or in the example app's demo mode.

```dart
final adapter = InMemoryShareIntentAdapter();
final service = ShareIntentService(port: adapter);

final seen = <SharedMedia>[];
final sub = service.sharedMediaStream.listen(seen.add);

adapter.emit(SharedMedia(content: 'hello from the share sheet'));
await Future<void>.delayed(Duration.zero);

expect(seen.single.content, 'hello from the share sheet');
await sub.cancel();
```

```mermaid
flowchart TD
    A["Start the example app"] --> B{"Flip the<br/>in-memory demo switch"}
    B -->|"off"| C["Real platform driver<br/>share from another app"]
    B -->|"on"| D["InMemoryShareIntentAdapter"]
    D --> E["Tap 'Simulate live share'"]
    E --> F["emit() → broadcast to listeners"]
    C --> F
    F --> G["'Live share stream' feed<br/>prepends the event"]
```

| | Real platform driver | In-memory adapter |
| --- | --- | --- |
| producer | the OS share sheet, via the native plugin | your own `emit()` call |
| where you see it | the "Live share stream" card in the example app | the same card, after "Simulate live share" |
| best for | manual device verification | unit and widget tests, CI, demos |

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L21-L37), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L63-L69), [main.dart](example/lib/main.dart#L157-L161), [main.dart](example/lib/main.dart#L250-L272), [README.md](example/README.md#L15-L18)

## Cold Start Is the One Asymmetry

A share that starts your process is a boot-time share, not a live one, and the difference is timing rather than API surface. On a cold launch the native code receives the intent or URL before the Dart isolate subscribes, so `eventSink` is still `nil` and the live emit is dropped; the same call also stores the media as the initial share, which is exactly what `getInitialSharedMedia()` later hands back. Warm launches behave identically on both paths — the live emit fires either way.

| Launch | Live stream | Boot-time read |
| --- | --- | --- |
| cold start (process created by the share) | event dropped — nobody was listening yet | returns the buffered share |
| warm start (app already running) | delivers the share to every listener | unchanged — still the last buffered value until reset |

Sources: [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L73-L79), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L208-L218), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L118-L120), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L150-L154)

## Troubleshooting

| Symptom | Likely cause | What to do |
| --- | --- | --- |
| no events arrive at all | you subscribed after the share, or you have no listener (all cancelled) | subscribe in `initState`; remember nothing is buffered |
| only one of two widgets sees a share | they are listening on streams from *different* port instances | resolve one service (DI singleton) and share it |
| the callback fires after the page is gone | the subscription was never cancelled | cancel in `dispose` |
| attachment path looks percent-encoded | expected on iOS/macOS, already decoded for you | do not decode again |
| `onError` fires with a channel error | the native half is not registered (desktop/web, plugin missing from the platform project) | run on Android/iOS/macOS, or use the in-memory adapter |
| the same share handled twice | both the boot read and the stream handled it | decide one owner per launch: cold start → boot read, warm → stream |

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L47-L59), [u8_test.dart](test/tdd/001-intents-port/u8_test.dart#L26-L63), [intents_suite_test.dart](test/intents_suite_test.dart#L340-L390), [main.dart](example/lib/main.dart#L163-L171)

## Where to Go Next

You now consume both halves of the inbound seam. Continue with [Recording Sent Messages to Drive Share-Menu Suggestions](5-recording-sent-messages-to-drive-share-menu-suggestions) to make your app appear as a suggested recipient, or jump to [Sending Text and Files Through the Native Share Surface](6-sending-text-and-files-through-the-native-share-surface) for the outbound direction. For the guarantees behind this page, read [Event-Channel Broadcast Guarantees and Stream Identity](19-event-channel-broadcast-guarantees-and-stream-identity); for the payload shape, see [SharedMedia and SharedAttachment Entity Shapes](13-sharedmedia-and-sharedattachment-entity-shapes) and [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec). If a path looks odd on Apple platforms, [The Apple Path Decoding Quirk and the kIsWeb Short-Circuit](18-the-apple-path-decoding-quirk-and-the-kisweb-short-circuit) explains why, and [Running the Example App in Platform and In-Memory Modes](7-running-the-example-app-in-platform-and-in-memory-modes) shows how to drive all of it locally.