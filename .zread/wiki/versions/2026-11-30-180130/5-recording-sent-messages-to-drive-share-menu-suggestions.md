Recording is the **outbound half of the inbound seam**: after your app sends content to a conversation, you tell the OS about that conversation so the system share menu can suggest it next time. This page is the complete recipe — the four arguments, the exact mapping onto the wire carrier, what each platform does with the record, and how to verify the call in pure Dart without a device. It deliberately stops at the seam: the wire codec, the Pigeon envelope rules, and the native donation internals each have their own deep-dive pages, linked at the end.

## What the Call Actually Does

`recordSentMessage` is the second operation of `ShareIntentPort`, and it is the only one that is neither a read nor a stream. The app calls it through the `ShareIntentService` facade, which delegates verbatim to the registered port; the platform driver wraps the arguments into a single `SharedMedia` carrier and posts it down the `recordSentMessage` Pigeon channel, where the native plugin turns it into a **conversation suggestion** — an Android dynamic shortcut, an iOS `INSendMessageIntent` donation, and (currently) nothing on macOS. The contract is fixed by spec-001 FR-007: the plugin's argument names and their mapping into the carrier must be preserved exactly, one record accumulates per call in call order, and omitted optionals are recorded as `null` rather than dropped or defaulted.

```mermaid
flowchart TD
    A["App: user sends to a conversation"] --> B["service.recordSentMessage(...)"]
    B --> C{"Which port is bound?"}
    C -->|"ShareIntentService.platform()"| D["MethodChannelShareIntentPort"]
    C -->|"direct construction / tests"| E["InMemoryShareIntentAdapter"]
    D --> F["SharedMedia carrier<br/>conversationName → speakableGroupName"]
    F --> G["BasicMessageChannel<br/>…ZuraffaIntentsApi.recordSentMessage"]
    G --> H["Native plugin donates the suggestion"]
    E --> I["sentMessageRecords.add(carrier)"]
    H --> J["OS share menu suggests the conversation"]
```

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L66-L80), [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L19-L29), [spec.md](specs/001-intents-port/spec.md#L193-L200)

## The Four Arguments

Two arguments are required and two are optional; there is no fifth knob. The names are the plugin's public vocabulary and are identical to `zikzak_share_handler`, which is why migration is a drop-in change.

| Argument | Required | Carrier field | Meaning |
| -------- | -------- | ------------- | ------- |
| `conversationIdentifier` | yes | `conversationIdentifier` | Stable ID of the conversation. On Android it becomes the dynamic-shortcut ID; on iOS it is the intent's `conversationIdentifier`. This is the value that comes back to you on a later inbound share. |
| `conversationName` | yes | `speakableGroupName` | Human-readable recipient name shown in the suggestion. |
| `conversationImageFilePath` | no | `imageFilePath` | Device path to the recipient's avatar. Android decodes it into an adaptive icon; iOS wraps it as an `INImage`. |
| `serviceName` | no | `serviceName` | Originating service label (e.g. `WhatsApp`, `iMessage`). Consumed by the iOS donation; the Android shortcut path does not read it. |

Sources: [share_intent_port.dart](lib/src/domain/intents/share_intent_port.dart#L19-L29), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L72-L89), [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L20-L38)

## Step 1 — Bind the Service

Use `ShareIntentService.platform()` when you want real OS suggestions, or construct `ShareIntentService()` directly for a pure-Dart run where the record lands in memory. If your app already uses a composition root, `registerShareIntentDependencies` binds the same platform driver as a lazy singleton, so repeated resolution yields the identical service.

| Construction | Inbound port | Recording destination |
| ------------- | ------------ | --------------------- |
| `ShareIntentService.platform()` | `MethodChannelShareIntentPort` | Native plugin (shortcut / intent donation) |
| `ShareIntentService()` | `InMemoryShareIntentAdapter` | `sentMessageRecords` list in memory |
| `registerShareIntentDependencies(getIt)` | `MethodChannelShareIntentPort` (lazy singleton) | Native plugin |

Sources: [share_intent_service.dart](lib/src/share_intent_service.dart#L48-L60), [share_intent_service.dart](lib/src/share_intent_service.dart#L134-L150), [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L14-L27)

## Step 2 — Record the Suggestion

Call the facade immediately after your own send completes. The call is fire-and-forget from the OS's perspective — it returns `Future<void>` that completes when the native side acknowledges with `{result: null}` — but it is *not* error-swallowing: a failed donation surfaces as a `PlatformException` you should catch, exactly as the example app does.

```dart
final intents = ShareIntentService.platform();

await intents.recordSentMessage(
  conversationIdentifier: 'conv-9',
  conversationName: 'Mom',
  conversationImageFilePath: '/tmp/mom.png',
  serviceName: 'WhatsApp',
);
```

The example app wires the same call to a four-field form, converting blank optional fields to `null` rather than empty strings, and reports failures in an error banner.

Sources: [main.dart](example/lib/main.dart#L119-L140), [main.dart](example/lib/main.dart#L280-L312), [README.md](README.md#L64-L70)

## Step 3 — Verify the Record Without a Device

The in-memory adapter is the **test double that plays the platform's producer role**: every `recordSentMessage` call appends one `SharedMedia` to an unmodifiable list, in call order, with the mapping already applied. That makes the whole recipe assertable in pure Dart — no channels, no simulator.

```dart
final adapter = InMemoryShareIntentAdapter();

await adapter.recordSentMessage(
  conversationIdentifier: 'conv-1',
  conversationName: 'Mom',
);
await adapter.recordSentMessage(
  conversationIdentifier: 'conv-2',
  conversationName: 'Dad',
  serviceName: 'Telegram',
);

expect(adapter.sentMessageRecords, hasLength(2));
expect(adapter.sentMessageRecords[0].speakableGroupName, 'Mom');
expect(adapter.sentMessageRecords[0].serviceName, isNull);
expect(adapter.sentMessageRecords[1].serviceName, 'Telegram');
```

Two properties are pinned by the suite and are worth relying on: records accumulate **one per call, in call order**, and omitted optionals read back as `null` — never as a default or a dropped key.

Sources: [in_memory_share_intent_adapter.dart](lib/src/data/intents/in_memory_share_intent_adapter.dart#L39-L61), [intents_suite_test.dart](test/intents_suite_test.dart#L298-L338), [u7_test.dart](test/tdd/001-intents-port/u7_test.dart#L18-L64)

## Argument Mapping and the Single-Element Envelope

The mapping is the load-bearing detail: a silent rename breaks the suggestions your users see, which is why the spec elevates it to a requirement and why the acceptance test drives the real method-channel port over a mocked messenger. Note the envelope shape — the payload is a **one-element list** containing the carrier, because the Pigeon native handlers cast argument 0.

| Layer | Shape |
| ----- | ----- |
| Dart call | `recordSentMessage(conversationIdentifier:, conversationName:, conversationImageFilePath:, serviceName:)` |
| Carrier | `SharedMedia(conversationIdentifier: …, speakableGroupName: conversationName, serviceName: …, imageFilePath: conversationImageFilePath)` |
| Wire payload | `<Object?>[SharedMedia]` — single element, mandatory |
| Channel | `dev.flutter.pigeon.ZuraffaIntentsApi.recordSentMessage` |
| Success reply | `{result: null}` → the future completes |

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L72-L89), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L24-L31), [a2_test.dart](test/tdd/002-publishable-plugin/a2_test.dart#L12-L48), [spec.md](specs/002-publishable-plugin/spec.md#L222-L230)

## What Each Platform Does With the Record

The Dart side is uniform; the native side is not. Android builds a conversation shortcut, iOS donates a send-message intent, and macOS accepts the call as a deliberate no-op — which means the same Dart code is correct everywhere, but the visible suggestion only appears on two of the three platforms.

| Platform | Native action | Fields consumed | Notes |
| -------- | ------------- | --------------- | ----- |
| Android | `ShortcutManagerCompat.addDynamicShortcuts` with `setIsConversation()`, category `<packageName>.dynamic_share_target`, long-lived | `conversationIdentifier`, `speakableGroupName`, `imageFilePath` | The shortcut's intent targets `<packageName>.MainActivity` with `ACTION_SEND`; `serviceName` is unused. |
| iOS | `INInteraction.donate` of an `INSendMessageIntent` | all four | Guarded by `#available(iOS 14.0, *)`; a nil carrier produces `NATIVE_ERR`; a donation error sets `NATIVE_ERR` via the completion. |
| macOS | none | — | The implementation body is an explicit "not implemented yet" no-op, so the call completes successfully. |

Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L50-L80), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L261-L298), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L185-L189)

## Error Behavior — the One Call That Throws

Recording is the exception to the package's "never throw" rule. That rule belongs to the *send* seam, where the outcome is a delivery-free `ShareSendResult`; recording has no result enum, so failures travel as exceptions and you own a single `catch`. The driver centralizes the translation: a missing channel becomes `channel-error`, and a wire error envelope becomes a `PlatformException` carrying the native `code`, `message`, and `details` verbatim.

| Situation | `recordSentMessage` | `shareText` / `shareFiles` (contrast) |
| --------- | ------------------- | ------------------------------------- |
| Native donation fails | throws `PlatformException(code: 'NATIVE_ERR', …)` | resolves `ShareSendResult.failure` |
| Channel not established (null reply) | throws `PlatformException(code: 'channel-error')` | resolves `ShareSendResult.failure` |
| Success | completes `void` | resolves `ShareSendResult.success` |
| Port-level error (test double) | surfaces unmodified, never wrapped | — |

Sources: [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L91-L100), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L444-L500), [share_sender_port.dart](lib/src/domain/outbound/share_sender_port.dart#L25-L28), [u9_test.dart](test/tdd/001-intents-port/u9_test.dart#L49-L59)

## Troubleshooting

| Symptom | Likely cause | Check |
| ------- | ------------ | ----- |
| No suggestion appears on macOS | Intent donation is not implemented there | Expected: the macOS body is a no-op |
| No suggestion on iOS 13 or older | The donation is behind `#available(iOS 14.0, *)` | Raise the deployment target or accept the silent skip |
| `PlatformException(code: 'channel-error')` | The native half is not registered for the bound messenger | Confirm you used `.platform()` or the composition root, not a bare port |
| Suggestion shows the wrong name | `conversationName` is the only label carrier | It maps to `speakableGroupName`; there is no separate display-name argument |
| Avatar missing on Android | `conversationImageFilePath` did not resolve to a decodable bitmap at that path | Verify the file exists at record time |
| Duplicate suggestions | Repeated records for the same `conversationIdentifier` | Android keys the shortcut by that identifier — record once per conversation |
| `NATIVE_ERR: Error: decoding SharedMedia` | The carrier arrived nil at the native handler | The Dart side always sends a one-element envelope; a custom caller may not |

Sources: [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L185-L189), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L261-L298), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L50-L80), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L96-L100)

## Migration Note and the Loop Back to Receiving

Coming from `zikzak_share_handler`, nothing changes in the call: same named arguments, same mapping, same accumulation semantics — only the entry point moves from the `ShareHandler` singleton to the injected `ShareIntentService`. The payoff is the closed loop: the `conversationIdentifier` you record is the same field that comes back populated on an inbound share when the user picks your suggestion, which is how a recorded recipient becomes a recognized sender.

| zikzak_share_handler | zuraffa_intents |
| -------------------- | --------------- |
| `ShareHandler.instance.recordSentMessage(...)` | `ShareIntentService.platform().recordSentMessage(...)` — same named arguments, same mapping |
| `platform_interface` instance swap | `ShareIntentPort` binding in the GetIt composition root, or inject a port |

Sources: [README.md](README.md#L128-L138), [shared_media.dart](lib/src/domain/entities/shared_media/shared_media.dart#L20-L23)

## Next Steps

Continue with [Sending Text and Files Through the Native Share Surface](6-sending-text-and-files-through-the-native-share-surface) for the outbound send seam that pairs with recording, or return to [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) to see where a recorded conversation reappears. For the mechanics behind the call, read [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec), [Pigeon Reply Envelopes: Result, Error, and Channel-Error Semantics](17-pigeon-reply-envelopes-result-error-and-channel-error-semantics), [Android Kotlin Plugin and Dynamic Shortcut Donation](23-android-kotlin-plugin-and-dynamic-shortcut-donation), and [iOS and macOS Swift Plugins, URL Schemes, and Intent Donation](24-ios-and-macos-swift-plugins-url-schemes-and-intent-donation). The guarantee that the Dart literals and the native trees cannot drift apart is covered in [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift).