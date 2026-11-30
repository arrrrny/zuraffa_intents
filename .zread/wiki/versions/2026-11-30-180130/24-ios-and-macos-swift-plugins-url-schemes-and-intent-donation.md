The Apple half of `zuraffa_intents` is not one plugin but **four Swift modules across two mirrored directory trees**, and the transport that connects them is not a method call — it is a custom URL scheme plus an App Group `UserDefaults` blob. A share extension writes a JSON payload into a shared container, opens `ShareMedia-<hostBundleId>://…?key=ShareKey`, and the host plugin decodes that URL in a lifecycle-delegate callback to feed both the cold-start buffer and the live event channel. This page is a code-archaeology read of `ios/` and `macos/`: the module topology that Flutter's CocoaPods and SPM paths both consume, the generated Pigeon carrier versus the hand-written plugin, the two divergent intake controllers, the URL-scheme handoff in both directions, the `@objc(handleOpenURLs:)` selector pin that the macOS receive path depends on, and the iOS-only `INSendMessageIntent` donation behind `recordSentMessage`. It stops where the Dart side begins, and it treats the repository's central constraint as a first-class fact: **no Swift in this repo is ever compiled by CI**, so every native guarantee is pinned as text by Dart tests.

Sources: [Package.swift](ios/zuraffa_intents/Package.swift#L1-L38), [pubspec.yaml](pubspec.yaml#L18-L30), [spec.md](specs/002-publishable-plugin/spec.md#L302-L311)

## Module Topology: Two Products per Platform, Two Manifests per Product

Each Apple platform ships the same three-file split into two Swift Package Manager targets, and the split is semantic rather than cosmetic: `zuraffa_intents_models` holds the wire entities **and** the share-extension view controllers, while `zuraffa_intents` holds the Flutter plugin and the generated Pigeon API. The models target is deliberately declared as a **static library product** so a host app's Share Extension target can link the controller and subclass it, which is exactly what the `open class` declarations are for.

```mermaid
flowchart TD
    subgraph iOS["ios/zuraffa_intents"]
        I1["Package.swift<br/>.iOS 15.6 · 2 products"]
        I2["podspec<br/>:ios 15.6 · swift 5.9"]
        I3["target zuraffa_intents_models<br/>SharedModels.swift<br/>ShareIntentIosViewController.swift"]
        I4["target zuraffa_intents<br/>ZuraffaIntentsPlugin.swift<br/>ZuraffaIntentsApi.swift"]
        I1 --> I3 --> I4
        I2 --> I3
        I2 --> I4
    end
    subgraph macOS["macos/zuraffa_intents"]
        M1["Package.swift<br/>.macOS 12.0 · 2 products"]
        M2["podspec<br/>:osx 12.0 · swift 5.9"]
        M3["target zuraffa_intents_models<br/>SharedModels.swift<br/>ShareIntentMacosViewController.swift"]
        M4["target zuraffa_intents<br/>ZuraffaIntentsPlugin.swift<br/>ZuraffaIntentsApi.swift"]
        M1 --> M3 --> M4
        M2 --> M3
        M2 --> M4
    end
```

| Concern | iOS declaration | macOS declaration |
| --- | --- | --- |
| Deployment floor (SPM) | `.iOS("15.6")` | `.macOS("12.0")` |
| Deployment floor (podspec) | `:ios, '15.6'` | `:osx, '12.0'` |
| Engine dependency | `s.dependency 'Flutter'` | `s.dependency 'FlutterMacOS'` |
| Models product | `.library(name: "zuraffa-intents-models", type: .static)` | identical |
| `pod_target_xcconfig` | `DEFINES_MODULE=YES`, excludes `i386` simulator arch | `DEFINES_MODULE=YES` only |
| Swift language version | `5.9` in both manifests | `5.9` in both manifests |
| `source_files` | both `Sources/**` subtrees, `public_header_files = []` | identical |

The dependency graph inside each package is a strict one-way edge — the plugin target depends on the models target and never the reverse — which is what allows the extension controller to be shipped without dragging `Flutter` into the extension process. Both manifests declare `dependencies: []`, so the only external linkage is the engine framework the podspec names.

Sources: [Package.swift](ios/zuraffa_intents/Package.swift#L9-L37), [zuraffa_intents.podspec](ios/zuraffa_intents.podspec#L17-L23), [Package.swift](macos/zuraffa_intents/Package.swift#L9-L37), [zuraffa_intents.podspec](macos/zuraffa_intents.podspec#L17-L23)

## The Generated Carrier and the Hand-Written Plugin

`ZuraffaIntentsApi.swift` is Pigeon output and carries three artifacts: a `FlutterStandardReader`/`Writer` pair that type-tags the entities, a `protocol ZuraffaIntentsApi` with exactly three requirements, and a setup function that binds three `FlutterBasicMessageChannel`s under the `dev.flutter.pigeon.ZuraffaIntentsApi.*` namespace. The reader registers tag `128` for `SharedAttachment` and tags `129` **and** `130` for `SharedMedia`; the writer mirrors that with a second `else if let _value = value as? SharedMedia` branch emitting `130`, which is unreachable because the `129` branch above it already matches the same type. The duplicate is faithful generated output, not a defect to clean up — the Dart codec accepts both tags for wire compatibility, so removing either side breaks a pinned contract.

| Element | iOS | macOS | Note |
| --- | --- | --- | --- |
| Import | `Flutter` | `FlutterMacOS` | only structural difference beyond whitespace |
| Codec reader tags | 128 / 129 / 130 | 128 / 129 / 130 | `130` decoded identically to `129` |
| Reader factory | `ZuraffaIntentsApiCodecReader.init(data: data)` (implicit return) | same | writer uses explicit `return` — asymmetry is generated |
| Protocol requirements | `getInitialSharedMedia`, `recordSentMessage`, `resetInitialSharedMedia` | identical | all use `AutoreleasingUnsafeMutablePointer<FlutterError?>` |
| Reply envelope | `wrapResult` → `["result": …, "error": {code,message,details}]` | identical | `NSNull()` for absent message/details |

The plugin class itself is where hand-written intent lives, and its registration surface differs in one important way: iOS registers as **both** an application and a scene delegate, gated on `#available(iOS 13.0, *)`, whereas macOS registers only as an application (lifecycle) delegate. Both keep a `public static let instance` singleton, with the comment in the iOS source stating the reason explicitly — a host that also links another library requiring `application(_:open:options:)` must be able to call the plugin directly from its own `AppDelegate`.

Sources: [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L24-L74), [ZuraffaIntentsApi.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L43-L57), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L20-L38), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L18-L29), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L33-L39)

## Extension Intake on iOS: Type Precedence Is the Vocabulary

The iOS controller is a `UIViewController` subclass available from iOS 14 in both the app and the app-extension context, and its `viewDidLoad` immediately spawns `Task { await handleInputItems() }`. Intake is a linear `hasItemConformingToTypeIdentifier` chain over `extensionContext?.inputItems`, and the **order of that chain is load-bearing**: `public.file-url` conforms to `public.url`, so the file check must precede the URL check or every shared file is consumed as text and the App Group copy never runs.

```mermaid
flowchart TD
    A[viewDidLoad → loadIds] --> B[Task: handleInputItems]
    B --> C{inputItems.first as? NSExtensionItem}
    C -- nil --> Z[dismissWithError / completeRequest]
    C -- yes --> D{for each attachment}
    D --> E{image?}
    E -- yes --> E1[handleImages → PNG in App Group]
    E -- no --> F{movie?}
    F -- yes --> F1[handleVideos → copy]
    F -- no --> G{fileURL?}
    G -- yes --> G1[handleFiles → copy]
    G -- no --> H{url?}
    H -- yes --> H1[handleUrl → sharedText]
    H -- no --> I{text?}
    I -- yes --> I1[handleText / vCard]
    I -- no --> J{data?}
    J -- yes --> J1[handleData → copy]
    J -- no --> K[log unhandled type]
    E1 & F1 & G1 & H1 & I1 & J1 & K --> L[redirectToHostApp]
    L --> M[saveSharedMedia → UserDefaults]
    M --> N[openHostAppUrl → completeRequest in completion]
```

| Branch | Loaded type identifier | Destination | Attachment type recorded |
| --- | --- | --- | --- |
| `handleImages` | `UTType.image` | App Group container, collision-suffixed `.png` | `.image` |
| `handleVideos` | `UTType.movie` | App Group container, sender file name | `.video` |
| `handleFiles` | `UTType.fileURL` | App Group container, sender file name | `.file` |
| `handleUrl` | `UTType.url` | `sharedText` (absolute string) | — |
| `handleText` | `UTType.text` | `sharedText`, with `CNContactVCardSerialization` round-trip | — |
| `handleData` | `UTType.data` | App Group container | `.file` |

Two hardenings in this file are documented in place and pinned by tests rather than left to memory. The intake uses `extensionContext?.inputItems ?? []` and never `inputItems[0]`, because a force-subscript traps on an empty or late items array; and `saveSharedMedia()` reads `NSExtensionContext.intent` **only** when the bundle's own `NSExtension → NSExtensionPointIdentifier` equals `com.apple.share-services`, because the property throws an uncaught Objective-C exception from any other extension point — the crash that killed a consumer's Action extension on every tap under iOS 26. The nested dictionary read is primary and the flat top-level key survives only as a fallback for hand-flattened `Info.plist`s.

Sources: [ShareIntentIosViewController.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentIosViewController.swift#L15-L59), [ShareIntentIosViewController.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentIosViewController.swift#L65-L116), [ShareIntentIosViewController.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentIosViewController.swift#L324-L383), [extension_intent_guard_test.dart](test/extension_intent_guard_test.dart#L37-L114), [CHANGELOG.md](CHANGELOG.md#L14-L27)

## Extension Intake on macOS: Same Contract, Different Mechanics

The macOS controller covers a narrower type set — `fileURL`, `url`, `text` only, with no image, movie, or data branch — and diverges from its iOS sibling in four mechanical ways that each exist for a stated reason. It logs through `os_log`/`Logger` under a `share-intake` category because a production app extension's stdout is never captured; it resolves the App Group container optionally and logs loudly instead of force-unwrapping; it uses `loadFileRepresentation` inside `withCheckedThrowingContinuation` so the copy happens while the provider-vended temporary URL is still valid; and it splits file handling into a `nonisolated` copy seam plus an actor-side dedup step, because the provider completion runs on an arbitrary queue.

| Concern | iOS controller | macOS controller |
| --- | --- | --- |
| Type branches | image, movie, fileURL, url, text, data | fileURL, url, text |
| Diagnostics | `print` | `Logger(subsystem:category: "share-intake")` |
| Container resolution | `containerURL(...)!` force-unwrap | `guard let … else { log; return nil }` |
| File load | `loadItem(forTypeIdentifier:)` | `loadFileRepresentation` + continuation |
| Name dedup | `usedFileNames` inline in `getFileName` | `uniqueDestination` (filesystem) + `dedupFileName` (actor) |
| Concurrency | plain `async` methods | `nonisolated` copy seam, actor-isolated dedup |
| Empty `AppGroupId` | not special-cased | treated as missing, with a log naming the Team-ID-prefix requirement |
| Extension → host open | `UIApplication.open` via responder-chain walk | `NSWorkspace.shared.open` with `promptsUserIfNeeded = false` |

The `promptsUserIfNeeded = false` line is not decoration: AppKit's default is `true`, which gated every extension-to-host open behind the "Keeping app data separate" confirmation. The prepared `NSWorkspace.OpenConfiguration` is bound to a local and then passed to the open call, and a guard test asserts both halves so hoisting the configuration without switching the argument cannot pass. Also pinned is the `item.isFileURL` routing inside `handleUrl`, which catches senders that register a file URL under `public.url` without `public.file-url` — branch order alone would let those cross the boundary as raw sender paths.

Sources: [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L6-L59), [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L61-L106), [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L142-L229), [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L263-L274), [macos_open_prompt_test.dart](test/macos_open_prompt_test.dart#L22-L43), [fix.md](.specify/bugs/macos-file-url-shadowing/fix.md#L10-L35)

## The URL Scheme Handoff and the App Group Payload

Both controllers converge on one handoff shape: encode a `SharedMedia` to JSON, store it in the App Group `UserDefaults` under the literal key `ShareKey`, then open `ShareMedia-<hostBundleId>://<hostBundleId>?key=ShareKey`. The host bundle identifier is derived by stripping the last dot-component from the extension's own identifier, and the App Group id comes from an `AppGroupId` `Info.plist` entry with `group.<hostBundleId>` as the fallback.

```mermaid
sequenceDiagram
    participant Ext as Share Extension
    participant DG as App Group UserDefaults
    participant OS as UIApplication / NSWorkspace
    participant Plugin as Host ZuraffaIntentsPlugin
    participant Dart
    Ext->>DG: set(json, forKey: "ShareKey") + synchronize
    Ext->>OS: open("ShareMedia-<hostId>://<hostId>?key=ShareKey")
    OS->>Plugin: application(_:open url:) / handleOpenURLs: / scene openURLContexts
    Plugin->>Plugin: hasMatchingSchemePrefix(url:)
    Plugin->>DG: object(forKey: params["key"])
    Plugin->>Plugin: JSONDecoder → SharedMedia<br/>getAbsolutePath per attachment
    Plugin->>Dart: eventSink?(media.toDictionary())
    Plugin->>Plugin: initialMedia = media (when setInitialData)
    Ext->>OS: completeRequest (inside open completion)
```

The prefix guard is the reason the scheme carries the bundle id: `hasMatchingSchemePrefix` accepts `ShareMedia-<own bundle id>` or any `file://` URL, and the source comment records the failure that motivated it — without the bundle id in the prefix, the first app alphabetically by bundle id was the one that opened. The `file://` arm is what makes `open -a <App> <file>` and drops work without an extension at all. Note the asymmetry inside `handleUrl`: when a URL matches the prefix but yields no decodable payload, the function falls through to `latestMedia = nil; return false`, so a partial batch can clear state an earlier URL in the same batch delivered — recorded as a deliberate non-change in the macOS fix report because `latestMedia` is currently write-only.

Sources: [ShareIntentIosViewController.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentIosViewController.swift#L309-L322), [ShareIntentIosViewController.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentIosViewController.swift#L385-L412), [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L231-L274), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L52-L60), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L184-L222), [fix.md](.specify/bugs/macos-open-url-receive/fix.md#L95-L98)

## Host-Side Reception on iOS: Six Entry Points, Two Values of `setInitialData`

iOS reception is spread across the pre-scene `UIApplicationDelegate` methods and the iOS 13+ `UISceneDelegate` methods, all funnelled into the same private `handleUrl(url:setInitialData:)`. The `setInitialData` flag is the cold-start switch: `true` writes `initialMedia` (what `getInitialSharedMedia()` later returns), `false` only emits live.

| Entry point | Availability | `setInitialData` | Return on non-match |
| --- | --- | --- | --- |
| `application(_:didFinishLaunchingWithOptions:)` — `LaunchOptionsKey.url` | iOS 2+ | `true` | `true` (lets other modules try) |
| same, `userActivityDictionary` → `webpageURL` | iOS 2+ | `true` | `true` |
| `application(_:open url:options:)` | iOS 2+ | `false` | `false` |
| `application(_:continue userActivity:restorationHandler:)` | iOS 2+ | `true` | `false` |
| `scene(_:openURLContexts:)` | iOS 13+ | `false` | `false` |
| `scene(_:continue:)` | iOS 13+ | `true` | `false` |
| `scene(_:willConnectTo:options:)` | iOS 13+ | `true` | `false` |

The return-value asymmetry on the launch path is intentional and documented in the source: returning `false` at launch can prevent other modules from receiving the URL, so a non-matching launch URL returns `true`. One structural detail deserves a device-build check rather than an assumption — `scene(_:willConnectTo:options:)` is declared here with a `Bool` return type, which differs from the UIKit requirement's `Void` signature, and since this repository never compiles Swift, nothing in CI would surface a conformance problem of that kind. The host-side example app confirms the scene-based shape is the expected one: its `Info.plist` declares `UIApplicationSceneManifest` with `UISceneDelegateClassName = $(PRODUCT_MODULE_NAME).SceneDelegate`, and its `SceneDelegate` is an empty `FlutterSceneDelegate` subclass — the plugin's own scene registration is what does the work, with zero host wiring.

Sources: [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L62-L182), [Info.plist](example/ios/Runner/Info.plist#L29-L48), [SceneDelegate.swift](example/ios/Runner/SceneDelegate.swift#L1-L7), [AppDelegate.swift](example/ios/Runner/AppDelegate.swift#L1-L17)

## Host-Side Reception on macOS: The Selector Pin

macOS reception is the repository's most instructive native defect, and the fix is a single attribute. `FlutterAppDelegate` — not the plugin — owns `NSApplication.delegate`, and it fans open-URL events out to registered lifecycle delegates by probing the **Objective-C selector** `handleOpenURLs:` with first-`YES`-wins semantics. Swift's importer renames that requirement to `handleOpen(_:)` under Swift 3's omit-needless-words rule, so a bare Swift implementation exports the selector `handleOpen:` — which the engine never probes. The plugin therefore pins the selector explicitly.

```mermaid
flowchart LR
    A["NSWorkspace / open -a"] --> B["FlutterAppDelegate<br/>application:openURLs:"]
    B --> C{"respondsToSelector:<br/>@selector(handleOpenURLs:)"}
    C -- "no (bare handleOpen:)" --> X["dropped — receive path inert"]
    C -- "yes (@objc pin)" --> D["handleOpen(_ urls:)"]
    D --> E{"hasMatchingSchemePrefix(url:)"}
    E -- yes --> F["handleUrl(url:, setInitialData: true)"]
    E -- no --> G["continue fan-out"]
```

Three points are settled by evidence recorded in the fix report rather than by inference. Renaming the Swift method to `handleOpenURLs(_:)` does not compile, because the generated engine interface marks the requirement `renamed: "handleOpen(_:)"` — verified on host Swift 6.2.4. A bare `handleOpen(_:)` answers `responds(to: Selector("handleOpenURLs:"))` as `false`, and the pinned version answers `true`. And the declared `FlutterAppLifecycleDelegate` conformance is documentation only, since every requirement of that protocol is `@optional`; the suite pins the conformance extension and the `@objc` pin, with an adjacency assertion so the attribute cannot drift onto a neighbouring method.

The other macOS entry points — `application(_:open urls:)`, `openFile`, `openFiles`, and `applicationDidFinishLaunching(_:)` — are retained deliberately. They are unreachable while `FlutterAppDelegate` owns the app delegate, but they remain correct for a host that wires the plugin as its own `NSApplication.delegate`, and the launch-userInfo path is a different delivery mechanism rather than the open-URL route.

Sources: [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L57-L123), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L196-L202), [assessment.md](.specify/bugs/macos-open-url-receive/assessment.md#L74-L111), [fix.md](.specify/bugs/macos-open-url-receive/fix.md#L16-L63), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L899-L985)

## Path Materialization Before the Wire

Every attachment path is rewritten once inside `handleUrl` before the payload reaches Dart, and the two implementations differ in ambition. iOS runs `getAbsolutePath(for:)`, which strips the `file://` scheme for file and `/var/mobile/Media` identifiers and otherwise treats the string as a `PHAsset` local identifier — fetching the asset and blocking on a `DispatchSemaphore` while `requestContentEditingInput` resolves a full-size image URL with network access allowed. macOS simply strips `file://` and returns everything else verbatim. This is the origin of the percent-encoded `URL.absoluteString` values that the Dart decoder must run through `Uri.decodeFull`, and it is why the decoding predicate is platform-conditional rather than payload-conditional.

| Input identifier shape | iOS result | macOS result |
| --- | --- | --- |
| `file://…` | scheme stripped | scheme stripped |
| `/var/mobile/Media…`, `/private/var/mobile…` | scheme stripped (no-op) | returned verbatim |
| `PHAsset` local id | resolved to full-size image URL, blocking | returned verbatim (no Photos lookup) |
| anything else | `nil` → original kept | returned verbatim |

Sources: [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L208-L252), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L156-L176), [share_intents_wire.dart](lib/src/platform/wire/share_intents_wire.dart#L41-L46)

## Intent Donation: iOS Only, One Error Path

`recordSentMessage` is the plugin's only outbound native behaviour on Apple platforms, and it exists on iOS alone. It builds an `INSendMessageIntent` from the `SharedMedia` conversation fields, attaches the avatar as an `INImage` keyed to the `speakableGroupName` parameter, wraps it in an `INInteraction`, and donates. Donation is what puts the conversation into the system share sheet's suggestions row.

```mermaid
sequenceDiagram
    participant Dart
    participant Api as ZuraffaIntentsApi channel
    participant Plugin
    participant SiriKit
    Dart->>Api: SharedMedia (tag 129 envelope)
    Api->>Plugin: recordSentMessage(media, &error)
    alt media is nil
        Plugin-->>Api: FlutterError(NATIVE_ERR, "Error: decoding SharedMedia")
    else iOS 14+
        Plugin->>Plugin: INSendMessageIntent(recipients: nil, type: .outgoingMessageText,<br/>speakableGroupName, conversationIdentifier, serviceName, sender: nil)
        Plugin->>Plugin: setImage(INImage(url:), forParameterNamed: \.speakableGroupName)
        Plugin->>SiriKit: INInteraction(intent, response: nil).donate
        SiriKit-->>Plugin: completion(err)
        Plugin-->>Api: err != nil ? NATIVE_ERR : nil
    else below iOS 14
        Plugin-->>Api: nil (silent no-op)
    end
```

| `SharedMedia` field | `INSendMessageIntent` parameter | Fallback |
| --- | --- | --- |
| `speakableGroupName` | `speakableGroupName` (`INSpeakableString`) | `"Unknown Contact"` |
| `conversationIdentifier` | `conversationIdentifier` | `nil` |
| `serviceName` | `serviceName` | `nil` |
| `imageFilePath` | `INImage` for `\.speakableGroupName` | skipped when absent |
| — | `recipients`, `sender`, `attachments`, `content` | always `nil` |
| — | `outgoingMessageType` | always `.outgoingMessageText` |

Two behaviours follow from the structure. The `#available(iOS 14.0, *)` gate means a pre-iOS-14 host receives **success** for a donation that never happened, so the port cannot report capability. And the macOS implementation is an empty body with the comment "Intent donation not implemented yet" — it returns success unconditionally, which keeps the Dart contract uniform while making the platform difference invisible to callers. The single error path that does exist is surfaced verbatim as `FlutterError(code: "NATIVE_ERR", message: "Error: donating insendmessage intent")`, and the Dart suite pins that exact triple as a `PlatformException` mapping.

Sources: [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L261-L298), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L185-L189), [ZuraffaIntentsApi.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsApi.swift#L97-L115), [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L322-L360), [SharedModels.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/SharedModels.swift#L34-L59)

## The Host Contract the Plugin Cannot Supply

Neither Apple tree declares a URL scheme, an App Group, or an extension target — the podspecs contribute only `source_files` and a module definition, and the plugin's own contribution to the host is code. The host application must therefore supply four things, and each has a distinct failure signature when missing.

| Host obligation | Where it is consumed | Failure when absent |
| --- | --- | --- |
| `CFBundleURLTypes` with scheme `ShareMedia-<bundleId>` | `hasMatchingSchemePrefix` | extension open never reaches the host; no boot share, no live event |
| `AppGroupId` `Info.plist` entry (host **and** extension) | `UserDefaults(suiteName:)` + `containerURL` | decode returns `nil` on iOS; macOS logs and drops attachments |
| `com.apple.security.application-groups` entitlement (macOS, Team-ID-prefixed) | `containerURL` in `getNewFileUrl` | macOS logs "cannot resolve App Group container" and skips the file |
| Share Extension target subclassing the shipped controller | `ShareIntentIosViewController` / `ShareIntentMacosViewController` | the app never appears in the share sheet |

The repository's own example does not attempt to satisfy these: neither `example/ios/Runner/Info.plist` nor the macOS example entitlements declare a URL scheme or an App Group, and the example documentation routes readers to in-memory mode or to adding the extension target in Xcode. The iOS setup note in the README is correspondingly terse — register the scheme and the extension with `AppGroupId`, and the flow is unchanged from the source plugin. On macOS specifically, the `group.<bundleId>` fallback is iOS-shaped and will not resolve, which is why the controller logs an error naming the Team ID prefix requirement at load time instead of failing silently.

Sources: [zuraffa_intents.podspec](ios/zuraffa_intents.podspec#L17-L23), [Info.plist](example/ios/Runner/Info.plist#L1-L28), [DebugProfile.entitlements](example/macos/Runner/DebugProfile.entitlements#L1-L13), [README.md](example/README.md#L27-L39), [README.md](README.md#L145-L149), [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L36-L51)

## How These Files Are Gated Without a Compiler

Because no Swift is compiled in this repository, correctness for the Apple trees is expressed as **textual contracts in Dart** — tests that read the Swift sources as strings and assert on their content. This is the same enforcement philosophy applied to the Kotlin half, extended here to cover selector names, branch order, and the presence of a `nonisolated` seam.

| Guard | File | What it pins |
| --- | --- | --- |
| U37 | `platform_interface_suite_test.dart` | all four `podspec`/`Package.swift` paths declared by `pubspec.yaml` exist; `CHANGELOG` head matches the package version |
| U38 | same | the event-channel literal is byte-identical in Dart, Kotlin, and both Swift plugins |
| U39 | same | the three Pigeon channel literals appear in Dart, Pigeon Java, and both Swift APIs |
| U40 | same | rebranded `ZuraffaIntentsPlugin` class present per platform; zero leftover `zikzak`/`ShareHandler` identifiers in native trees |
| U42 | same | `@objc(handleOpenURLs:)` present, adjacent to `handleOpen(_ urls:)`, body reuses the prefix guard and `setInitialData: true`, conformance extension declared |
| file-url shadowing | `macos_file_url_shadowing_test.dart` | `fileURLType` precedes `urlContentType` on both platforms; `loadFileRepresentation` used; `getNewFileUrl` returns optional; guarded query parsing; `isFileURL` routing; empty `AppGroupId` treated as missing |
| open-prompt | `macos_open_prompt_test.dart` | `promptsUserIfNeeded = false` set and the prepared configuration reaches the open call |
| extension intent | `extension_intent_guard_test.dart` | nested `NSExtensionPointIdentifier` read, share-point allowlist, no `inputItems[0]`, explicit failure paths on both platforms |

The blind spot is the same one the Android page documents, and it should be stated plainly rather than implied: these assertions prove that literals and shapes agree, not that the modules compile, that `UTType` resolves in the iOS controller (which references it without an explicit `import UniformTypeIdentifiers`, unlike its macOS sibling), or that a donated intent resolves. The macOS fix report names the only local compile gate available — `swift build --target zuraffa_intents` with `-F` pointed at the engine's `FlutterMacOS.xcframework` — and notes that CI never runs it, so the first downstream host build that links the SPM product is what actually gates the semantics.

Sources: [platform_interface_suite_test.dart](test/platform_interface_suite_test.dart#L704-L794), [macos_file_url_shadowing_test.dart](test/macos_file_url_shadowing_test.dart#L37-L166), [extension_intent_guard_test.dart](test/extension_intent_guard_test.dart#L116-L163), [test.yml](.github/workflows/test.yml#L1-L45), [fix.md](.specify/bugs/macos-open-url-receive/fix.md#L104-L113), [ShareIntentIosViewController.swift](ios/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentIosViewController.swift#L8-L27), [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L1-L4)

## Operational Notes

| Observation | Consequence |
| --- | --- |
| `customSchemePrefix` is a `private var`, never mutated | the scheme is effectively the constant `ShareMedia`; changing it requires host `Info.plist` changes too |
| `initialMedia` cleared only by `resetInitialSharedMedia` | boot share is repeatable until Dart resets it, on both platforms |
| `latestMedia` written and cleared, never read | partial-batch behaviour is unobservable today; recorded as follow-up |
| iOS `URL.queryDictionary` indexes `components[1]` unguarded | an `=`-less query parameter traps the host; the macOS copy was hardened, the iOS copy was not |
| iOS PHAsset resolution blocks on a semaphore | attachment rewriting is synchronous on the URL callback path |
| macOS `dedupFileName` runs on the actor after a `nonisolated` copy | a rename failure logs and keeps the original name rather than dropping the file |
| macOS open completion ignores the open result | a failed open still calls `completeRequest`; the share disappears with no user signal |
| `eventSink` is a single field, never cleared on teardown | one live subscriber; fan-out is Dart-side |
| no Swift compiled in CI | a native edit is validated by text assertions plus the first downstream host build |

Sources: [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L11-L23), [ZuraffaIntentsPlugin.swift](ios/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L305-L324), [ZuraffaIntentsPlugin.swift](macos/zuraffa_intents/Sources/zuraffa_intents/ZuraffaIntentsPlugin.swift#L204-L223), [ShareIntentMacosViewController.swift](macos/zuraffa_intents/Sources/zuraffa_intents_models/ShareIntentMacosViewController.swift#L316-L347), [fix.md](.specify/bugs/macos-open-prompt-suppression/fix.md#L60-L66)

## Where to Go Next

The sibling native half is [Android Kotlin Plugin and Dynamic Shortcut Donation](23-android-kotlin-plugin-and-dynamic-shortcut-donation), which covers the same two responsibilities over activity intents instead of URL schemes; the enforcement mechanism every guard on this page belongs to is dissected in [Enforcing Dart–Native Consistency Against Silent Drift](25-enforcing-dart-native-consistency-against-silent-drift). For the wire vocabulary the Swift carriers serialize, read [Channel Names, Nine-Key Wire Maps, and the Type-Tagged Codec](16-channel-names-nine-key-wire-maps-and-the-type-tagged-codec), [Pigeon Reply Envelopes: Result, Error, and Channel-Error Semantics](17-pigeon-reply-envelopes-result-error-and-channel-error-semantics), and [Attachment Type Declaration Order as Wire Vocabulary](14-attachment-type-declaration-order-as-wire-vocabulary); for why the paths this page materializes arrive percent-encoded on the Dart side, read [The Apple Path Decoding Quirk and the kIsWeb Short-Circuit](18-the-apple-path-decoding-quirk-and-the-kisweb-short-circuit). On the consuming side, [Receiving the Boot-Time Initial Share, Repeatably Until Reset](3-receiving-the-boot-time-initial-share-repeatably-until-reset) explains how `initialMedia` surfaces to Dart, [Consuming Live Shares from the Broadcast Stream](4-consuming-live-shares-from-the-broadcast-stream) covers the single-sink event channel, and [Recording Sent Messages to Drive Share-Menu Suggestions](5-recording-sent-messages-to-drive-share-menu-suggestions) covers the donation call from the app's point of view. To confirm the deployment floors and manifest shapes against the release gate, see [Platform Support Matrix and Publish Readiness Checklist](29-platform-support-matrix-and-publish-readiness-checklist).