The `android/` tree is the smallest of the three native halves and the only one that carries **two independent outbound behaviours**: it decodes inbound `ACTION_SEND` / `ACTION_SEND_MULTIPLE` intents into the Pigeon wire shape, and it donates conversation shortcuts into the system share sheet when Dart calls `recordSentMessage`. Everything else in the directory exists to serve those two paths — a generated Pigeon Java carrier, a URI-to-file-path materializer, and a Gradle module description that pins the toolchain. This page is a code-archaeology read of that module for developers who need to change it without desynchronizing it from the Dart driver, and it deliberately stops where the Swift halves begin.

Two facts frame the whole module. First, the plugin's own manifest is an empty `<manifest>` element, so the Android half contributes **no** intent filters, no activity, and no permissions — the host application owns all of it. Second, the native trees are never compiled in this repository's CI; they are pinned as *text* by a Dart-side consistency suite, which changes what "correct" means for an edit here.

Sources: [AndroidManifest.xml](android/src/main/AndroidManifest.xml#L1-L3), [spec.md](specs/002-publishable-plugin/spec.md#L302-L311), [test.yml](.github/workflows/test.yml#L1-L45)

## Module Shape and Toolchain Pins

Three source files plus one Gradle module description make up the Android half. The split is not cosmetic: the Kotlin file is hand-written plugin logic, the Java file is machine-generated Pigeon output that must never be hand-edited, and `FileDirectory.kt` is a vendored utility whose provenance is stated in its own KDoc. The Gradle script registers `src/main/kotlin` as a Java source directory in addition to the default `src/main/java`, which is why the generated Java carrier and the Kotlin plugin coexist in one module without a separate source set.

| Path | Origin | Responsibility |
| --- | --- | --- |
| `src/main/kotlin/…/ZuraffaIntentsPlugin.kt` | hand-written | engine/activity lifecycle, intent decoding, shortcut donation, event-channel sink |
| `src/main/java/…/Messages.java` | Pigeon v3.0.3 | `SharedMedia`/`SharedAttachment` carriers, type-tagged codec, three `BasicMessageChannel`s |
| `src/main/kotlin/…/FileDirectory.kt` | vendored (KDoc credits paulburke) | `content://` / `DocumentsContract` URI → absolute or cache-copied file path |
| `src/main/AndroidManifest.xml` | hand-written, empty | nothing — host app declares filters and the receiving activity |
| `build.gradle.kts` / `settings.gradle.kts` | hand-written | `compileSdk 36`, `minSdk 16`, Java/JVM 11, Kotlin 2.1.0, Gradle 8.10.2, `androidx.sharetarget:1.2.0` |

The Kotlin language version is not declared in the module script at all; it is resolved centrally through a `resolutionStrategy.eachPlugin` rule that rewrites `org.jetbrains.kotlin.android` to `2.1.0`, while the module pins only the *target* (`jvmTarget = JVM_11`, `sourceCompatibility`/`targetCompatibility` 11). That asymmetry is the reason a Kotlin-version bump is a one-line change in `settings.gradle.kts` rather than a module edit.

Sources: [build.gradle.kts](android/build.gradle.kts#L1-L34), [settings.gradle.kts](android/settings.gradle.kts#L1-L19), [gradle-wrapper.properties](android/gradle/wrapper/gradle-wrapper.properties#L1-L5), [pubspec.yaml](pubspec.yaml#L19-L30)

## Engine and Activity Attachment

The plugin implements five interfaces at once — `FlutterPlugin`, `Messages.ZuraffaIntentsApi`, `EventChannel.StreamHandler`, `ActivityAware`, and `PluginRegistry.NewIntentListener` — and the order in which the engine drives them determines which fields are live. The diagram below shows the attachment sequence and which member each callback populates; read it top-down, since every later callback assumes the engine-level fields already exist.

```mermaid
sequenceDiagram
    participant Engine
    participant Plugin as ZuraffaIntentsPlugin
    participant Activity
    Engine->>Plugin: onAttachedToEngine(binding)
    Note over Plugin: applicationContext = binding.applicationContext<br/>Messages.ZuraffaIntentsApi.setup(messenger, this)<br/>EventChannel(kEventsChannel).setStreamHandler(this)
    Engine->>Plugin: onAttachedToActivity(binding)
    Note over Plugin: binding.addOnNewIntentListener(this)<br/>FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY ? log skip<br/>: handleIntent(activity.intent, initial = true)
    Activity-->>Plugin: onNewIntent(intent)
    Note over Plugin: handleIntent(intent, initial = false)
    Engine->>Plugin: onDetachedFromActivity()
    Note over Plugin: removeOnNewIntentListener(this)
    Engine->>Plugin: onDetachedFromEngine(binding)
    Note over Plugin: setup(messenger, null) only
```

Three properties of this lifecycle are load-bearing and easy to break. The **history guard** runs before any decoding: when `FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY` is set, the plugin logs a warning and skips `handleIntent` entirely, so a relaunch from the task list never produces a phantom boot share. **Configuration changes** remove and re-add the new-intent listener without touching `initialMedia`, so a rotation does not lose the cold-start payload. And `onDetachedFromEngine` unregisters only the Pigeon API — it does not clear `initialMedia`, does not null `eventSink`, and does not detach the event-channel stream handler, so those three fields outlive the engine-level registration in the current code.

| Callback | Mutates | Does not touch |
| --- | --- | --- |
| `onAttachedToEngine` | `applicationContext`, Pigeon API, `eventChannel` | `initialMedia`, `eventSink`, `binding` |
| `onAttachedToActivity` | `binding`, new-intent listener, `initialMedia` (via `handleIntent`) | Pigeon API, `eventChannel` |
| `onDetachedFromActivityForConfigChanges` | removes listener | `binding` (kept for reattach) |
| `onReattachedToActivityForConfigChanges` | `binding`, re-adds listener | `initialMedia` |
| `onDetachedFromActivity` | removes listener | `binding` |
| `onDetachedFromEngine` | Pigeon API → `null` | `initialMedia`, `eventSink`, `eventChannel` |

Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L24-L44), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L86-L121)

## Decoding an Incoming Intent

`handleIntent` is a three-way branch on `(intent.type, intent.action)`, and the branch table is the specification — there is no other place where the accepted share vocabulary is written down. The subject is read unconditionally before the branch, so `EXTRA_SUBJECT` survives even for media shares. The conversation identifier is read from **two** keys, the shortcut round-trip key first, which is what makes a donated shortcut's `ACTION_SEND` distinguishable from a plain share.

```mermaid
flowchart TD
    A[handleIntent intent, initial] --> B[subject = EXTRA_SUBJECT]
    B --> C{type starts with text?}
    C -- no --> D{action is SEND or SEND_MULTIPLE?}
    D -- yes --> E[attachments = attachmentsFromIntent<br/>text = null]
    D -- no --> F[attachments = null<br/>text = null]
    C -- yes or null --> G{action is SEND?}
    G -- no --> F
    G -- yes --> H[text = EXTRA_TEXT]
    H --> I{text == null?}
    I -- yes --> J[attachments = attachmentsFromIntent]
    I -- no --> K[attachments = null]
    E --> L[conversationIdentifier =<br/>shortcut.ID ?: conversationIdentifier]
    F --> L
    J --> L
    K --> L
    L --> M{attachments or text or<br/>conversationIdentifier non-null?}
    M -- no --> N[drop: nothing emitted]
    M -- yes --> O[build SharedMedia]
    O --> P{initial?}
    P -- yes --> Q[initialMedia = media]
    P -- no --> R[skip initial buffer]
    Q --> S[eventSink.success media.toMap]
    R --> S
```

The table below is the branch behaviour in full, including the two cases that silently produce nothing. A `text/*` share sent with `ACTION_SEND_MULTIPLE` falls into the final `else` and yields neither text nor attachments; a text share whose `EXTRA_TEXT` is absent and whose `EXTRA_STREAM` is absent yields `text == null` and `attachments == null`, so nothing is emitted unless a conversation identifier is present.

| `intent.type` | `intent.action` | `content` | `attachments` |
| --- | --- | --- | --- |
| not `text*` | `SEND` / `SEND_MULTIPLE` | `null` | from `EXTRA_STREAM` (single or list) |
| `null` or `text*` | `SEND` | `EXTRA_TEXT`, else `null` | from `EXTRA_STREAM` only when text is `null` |
| anything else | anything else | `null` | `null` |

Emission is unconditional once the payload is non-empty: an `initial = true` decode stores the media in `initialMedia` **and** still pushes it to the event sink, while `onNewIntent` decodes with `initial = false` and returns `false`, leaving the intent unconsumed for the activity. The single `eventSink` field means the native side supports exactly one live subscriber at a time — the Dart-side broadcast semantics are produced by `receiveBroadcastStream()`, not by the plugin.

Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L118-L155), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L157-L194), [method_channel_share_intent_port.dart](lib/src/platform/method_channel/method_channel_share_intent_port.dart#L102-L112)

## Materializing a Path from a URI

Android hands the plugin a `content://` URI, but the wire contract carries a **path**, so `FileDirectory.getAbsolutePath` is the seam where the platform's URI world is flattened into the plugin's string world. The strategy is chosen by authority, and only one branch returns a path that was not written to disk.

| URI shape | Detection | Strategy | Returned value |
| --- | --- | --- | --- |
| external storage document | authority `com.android.externalstorage.documents` | copy into `cacheDir` under the last path segment | cache file absolute path |
| downloads document | authority `com.android.providers.downloads.documents` | rewrite to `content://downloads/public_downloads/<id>`, read `_data`; on exception retry `_data` on the original URI | `_data` column, or `null` |
| media document | authority `com.android.providers.media.documents` | split doc id on `:`, map `image`/`video`/`audio` to the matching `MediaStore` collection, query `_id=?` | `_data` column, or `null` |
| any other `content` scheme | scheme equals `content` | `getDataColumn` with no selection | `_data`, or a cache copy |
| anything else | fallback | none | `uri.path` |

Inside `getDataColumn` there is a second, less obvious fork: when the URI has an authority **and** no selection was supplied, the method never reads `_data` at all — it queries `_display_name`, allocates a unique name in `cacheDir`, and streams the content into that file. Only the selection-supplied path (the media-document branch) reads the `_data` column directly. The synthesized-name branch runs when `_display_name` is unavailable, producing `IMG_<epoch>.<ext>`, `VID_<epoch>.<ext>`, or `FILE_<epoch>.<ext>` with the extension resolved through `MimeTypeMap`.

Two implementation details matter for anyone touching this file. Uniqueness is enforced by a **process-wide** `mutableSetOf<String>` held on the `object`, which is neither synchronized nor bounded — concurrent materialization from two isolates' worth of platform threads can hand out the same name, and the set only grows. And the attachment type is derived from the *file name*, not the content: `URLConnection.guessContentTypeFromName(path)` in `getAttachmentType` means an extensionless or unknown-extension file is classified as `file` regardless of its real MIME type.

Sources: [FileDirectory.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/FileDirectory.kt#L17-L71), [FileDirectory.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/FileDirectory.kt#L83-L139), [FileDirectory.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/FileDirectory.kt#L147-L165), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L175-L194)

## Donating Dynamic Shortcuts

`recordSentMessage` is the outbound half, and it is the only place in the module that *writes* to the operating system rather than reading from it. The method builds one `ShortcutInfoCompat` and one `Person`, then hands the shortcut to `ShortcutManagerCompat.addDynamicShortcuts`. Every field on the shortcut is a fallback, not a requirement: the conversation identifier doubles as the shortcut id with `""` as the fallback, and the group name doubles as the short label with `"Unknown"` as the fallback.

```mermaid
flowchart TD
    A[recordSentMessage media] --> B[packageName = applicationContext.packageName]
    B --> C[Intent applicationContext<br/>Class.forName packageName.MainActivity<br/>action = ACTION_SEND<br/>extra conversationIdentifier]
    C --> D[shortcutTarget = packageName.dynamic_share_target]
    D --> E[ShortcutInfoCompat.Builder<br/>id = conversationIdentifier ?: empty<br/>shortLabel = speakableGroupName ?: Unknown]
    E --> F[setIsConversation<br/>setCategories shortcutTarget<br/>setIntent intent<br/>setLongLived true]
    F --> G{imageFilePath != null?}
    G -- yes --> H[BitmapFactory.decodeFile<br/>IconCompat.createWithAdaptiveBitmap]
    H --> I[shortcut icon + person icon]
    G -- no --> J[Person key + name only]
    I --> K[setPerson]
    J --> K
    K --> L[addDynamicShortcuts listOf shortcut]
```

| Builder call | Source field | Fallback / constant |
| --- | --- | --- |
| shortcut id | `conversationIdentifier` | `""` |
| `setShortLabel` | `speakableGroupName` | `"Unknown"` |
| `setCategories` | — | `setOf("<packageName>.dynamic_share_target")` |
| `setIntent` | `conversationIdentifier` (extra) | explicit `Class.forName("<packageName>.MainActivity")`, `ACTION_SEND` |
| `setLongLived` | — | `true` |
| `setIsConversation` | — | present |
| `Person.key` / `Person.name` | `conversationIdentifier` / `speakableGroupName` | none |
| shortcut + person icon | `imageFilePath` | none when the path is null |

The reflection in `Class.forName("$packageName.MainActivity")` is the module's hardest coupling: the donated shortcut resolves its target activity **by name**, so renaming or repackaging the host activity breaks donation at runtime with `ClassNotFoundException` rather than at build time. The round trip closes in `handleIntent`, which reads `android.intent.extra.shortcut.ID` before the custom `conversationIdentifier` key — the same value the shortcut put on the intent — which is why a share arriving from the donated shortcut is recognizable as a conversation share even when the sending app sets no other metadata.

Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L50-L80), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L149-L151), [README.md](README.md#L151-L155)

## The Pigeon Java Envelope

`Messages.java` is generated output (Pigeon v3.0.3) and is the only Android file that speaks the binary codec. Its codec registers `SharedAttachment` under tag `128` and `SharedMedia` under **both** `129` and `130`, with the same `fromMap` behind each — a duplicate registration the Dart driver mirrors deliberately rather than "fixing", because both tags are accepted on read for wire compatibility. Outbound replies are envelopes: `{result: …}` on success, `{error: {code, message, details}}` on failure, where `code` is the *exception class simple name* and `details` carries the cause plus a full stack trace.

| Tag | Registered type | Dart counterpart |
| --- | --- | --- |
| `128` | `SharedAttachment` | `kSharedAttachmentTag` |
| `129` | `SharedMedia` | `kSharedMediaTag` (outgoing envelope) |
| `130` | `SharedMedia` (duplicate) | `kSharedMediaLegacyTag` |

`SharedMedia.toMap()` always emits all nine keys, and it normalizes an empty attachment list to `null` — so the empty-list case is indistinguishable from the absent case in the Android→Dart direction. That is a real asymmetry with the Dart wire map, which emits `[]` for a non-null empty list; the decode side papers over it because the Java `fromMap` also turns `null` into an empty list. The attachment type rides as the **declaration-order index** (`image` 0, `video` 1, `audio` 2, `file` 3), which is the wire vocabulary reordering would break.

Sources: [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L1-L35), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L209-L251), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L258-L296), [Messages.java](android/src/main/java/dev/zuraffa/zuraffa_intents/Messages.java#L385-L391), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L33-L72)

## What the Consistency Suite Pins — and What It Cannot

Because no Android toolchain runs in CI, every guarantee about this module is a **text-level** assertion executed by `flutter test`. Four suite behaviours plus two TDD behaviours cover the Android half, and each one names the exact file it reads, which is why a rename in Kotlin becomes a red test rather than a silent divergence.

| Behaviour | Assertion on the Android tree |
| --- | --- |
| U38 | `ZuraffaIntentsPlugin.kt` contains `"dev.zuraffa.zuraffa_intents/sharedMediaStream"` |
| U39 | `Messages.java` contains all three `dev.flutter.pigeon.ZuraffaIntentsApi.*` literals |
| U40 | plugin declares `class ZuraffaIntentsPlugin`; zero `zikzak`/`ShareHandler`/`share_handler` occurrences in any `.kt`/`.java`/`.swift`/`.cc`/`.cpp`/`.h` under `android`, `ios`, `macos` |
| U41 | `Messages.java` emits `toMapResult.put("<key>"` for all nine `SharedMedia` keys |
| A7 / U10 | same literals pinned from the spec-002 TDD lane, plus `android/src/main/AndroidManifest.xml` must exist |

The suite's blind spot is exactly the boundary of text matching: it proves the literals and key names agree, not that the module compiles, that `minSdk 16` is compatible with `androidx.sharetarget:1.2.0`, or that the donated shortcut resolves its activity. Those remain device-matrix concerns by explicit design. The host-side requirements the empty plugin manifest implies are also unpinned — the example app supplies them, declaring `singleTop` plus `SEND`/`SEND_MULTIPLE` filters for `text/plain`, `image/*`, and `video/*` on `.MainActivity`, and the plugin's history guard and `onNewIntent` path only behave as documented when `singleTop` is present.

Sources: [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L726-L897), [a7_test.dart](test/tdd/002-publishable-plugin/a7_test.dart#L13-L63), [u10_test.dart](test/tdd/002-publishable-plugin/u10_test.dart#L12-L80), [spec.md](specs/002-publishable-plugin/spec.md#L250-L259), [AndroidManifest.xml](example/android/app/src/main/AndroidManifest.xml#L6-L37)

## Operational Notes

| Observation | Consequence |
| --- | --- |
| plugin manifest is empty | host app must declare the share intent filters and the receiving activity |
| shortcut target resolved by `Class.forName("<pkg>.MainActivity")` | renaming the activity breaks donation at runtime, not at build time |
| `eventSink` is a single field; no `setStreamHandler(null)` on engine detach | one live subscriber; fan-out is Dart-side |
| `usedFileNames` is an unsynchronized, unbounded process-wide set | duplicate cache names are possible under concurrency |
| attachment type from `guessContentTypeFromName` | unknown extensions classify as `file` |
| `getParcelableExtra` / `getParcelableArrayListExtra` used without the API-33 overloads | deprecated but functional across the declared `minSdk 16` range |
| `DocumentsContract` paths guarded by `Build.VERSION.SDK_INT >= KITKAT` | pre-KITKAT devices fall through to the `content` scheme or `uri.path` |
| natives not compiled in CI | a Kotlin edit is validated only by text assertions plus the device matrix |

Sources: [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L42-L44), [ZuraffaIntentsPlugin.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/ZuraffaIntentsPlugin.kt#L157-L173), [FileDirectory.kt](android/src/main/kotlin/dev/zuraffa/zuraffa_intents/FileDirectory.kt#L19-L33), [build.gradle.kts](android/build.gradle.kts#L20-L22)

## Where to Go Next

Continue with the sibling native half in [iOS and macOS Swift Plugins, URL Schemes, and Intent Donation](24-ios-and-macos-swift-plugins-url-schemes-and-intent-donation), which covers the same two responsibilities over a different transport (URL schemes and `FlutterAppLifecycleDelegate` instead of activity intents). For the enforcement mechanism this page leans on, read [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift), and for the wire vocabulary itself, [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec) and [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary). On the consuming side, [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset) explains how `initialMedia` and the history guard surface to Dart, [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) covers the single-sink event channel, and [Recording Sent Messages to Drive Share-Menu Suggestions](5-recording-sent-messages-to-drive-share-menu-suggestions) covers the donation call from the app's point of view.