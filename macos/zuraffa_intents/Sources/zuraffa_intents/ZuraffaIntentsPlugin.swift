import FlutterMacOS
import Foundation
import Intents
import zuraffa_intents_models

public class ZuraffaIntentsPlugin: NSObject, FlutterPlugin, FlutterStreamHandler,
    ZuraffaIntentsApi
{

    static let kEventsChannel = "dev.zuraffa.zuraffa_intents/sharedMediaStream"

    private var customSchemePrefix = "ShareMedia"

    private var initialMedia: SharedMedia? = nil
    private var latestMedia: SharedMedia? = nil

    private var eventSink: FlutterEventSink? = nil

    public static let instance = ZuraffaIntentsPlugin()

    public static func register(with registrar: FlutterPluginRegistrar) {
        let messenger: FlutterBinaryMessenger = registrar.messenger
        let api: ZuraffaIntentsApi & NSObjectProtocol = instance
        ZuraffaIntentsApiSetup(messenger, api)

        let eventsChannel = FlutterEventChannel(name: kEventsChannel, binaryMessenger: messenger)
        eventsChannel.setStreamHandler(instance)

        registrar.addApplicationDelegate(instance)
    }

    public func onListen(
        withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink
    ) -> FlutterError? {
        eventSink = events
        return nil
    }

    public func onCancel(withArguments arguments: Any?) -> FlutterError? {
        eventSink = nil
        return nil
    }

    public func hasMatchingSchemePrefix(url: URL?) -> Bool {
        guard let url = url else { return false }
        if let appDomain = Bundle.main.bundleIdentifier,
           url.absoluteString.hasPrefix("\(customSchemePrefix)-\(appDomain)") { return true }
        return isContainerFileURL(url)
    }

    // Same scoping as iOS: a file:// URL is claimed only when it points inside
    // this plugin's App Group container; any other file:// URL must fall
    // through to the other handlers instead of being swallowed (#78).
    private func isContainerFileURL(_ url: URL) -> Bool {
        guard url.isFileURL else { return false }
        let appGroupId = (Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String)
            ?? "group.\(Bundle.main.bundleIdentifier!)"
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else { return false }
        return url.path.hasPrefix(container.path)
    }

    public func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool)
        -> Bool
    {
        return true
    }

    /// The lifecycle-delegate open-URL hook `FlutterAppDelegate` actually
    /// calls: it probes the *Objective-C selector* `handleOpenURLs:` on every
    /// registered delegate (`FlutterAppDelegate.mm`, `application:openURLs:`).
    /// Swift's importer renames the protocol requirement to `handleOpen(_:)`
    /// (Swift 3 omit-needless-words), but the runtime only knows the selector:
    /// a method named `handleOpen(_:)` is exported as `handleOpen:`, which the
    /// engine never probes — verified on host Swift 6.2.4 with
    /// `responds(to: Selector("handleOpenURLs:"))` (false bare, true pinned).
    /// Hence the explicit `@objc` pin; the `FlutterAppLifecycleDelegate`
    /// conformance declared below keeps the contract visible.
    @objc(handleOpenURLs:)
    public func handleOpen(_ urls: [URL]) -> Bool {
        return handleUrls(urls, setInitialData: true)
    }

    public func application(_ application: NSApplication, open urls: [URL]) {
        _ = handleUrls(urls, setInitialData: true)
    }

    public func application(_ sender: NSApplication, openFile filename: String) -> Bool {
        return handleUrls([URL(fileURLWithPath: filename)], setInitialData: false)
    }

    public func application(_ sender: NSApplication, openFiles filenames: [String]) -> Bool {
        return handleUrls(filenames.map { URL(fileURLWithPath: $0) }, setInitialData: false)
    }

    public func applicationDidFinishLaunching(_ notification: Notification) {
        if let userDefaults = notification.userInfo?[
            NSApplication.launchUserNotificationUserInfoKey] as? [AnyHashable: Any]
        {
            for (_, value) in userDefaults {
                if let url = value as? URL {
                    if hasMatchingSchemePrefix(url: url) {
                        _ = handleUrl(url: url, setInitialData: true)
                    }
                }
            }
        }
    }

    private func mediaFor(url: URL) -> SharedMedia? {
        let appGroupId =
            (Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String)
            ?? "group.\(Bundle.main.bundleIdentifier!)"
        let userDefaults = UserDefaults(suiteName: appGroupId)

        var sharedMedia: SharedMedia?

        let params = url.queryDictionary
        if let sharedPreferencesKey = params?["key"] {
            if let data = userDefaults?.object(forKey: sharedPreferencesKey) as? Data {
                sharedMedia = try? JSONDecoder().decode(SharedMedia.self, from: data)
            }
        } else if url.absoluteString.hasPrefix("file://") {
            sharedMedia = SharedMedia.init(
                attachments: [
                    SharedAttachment.init(
                        path: url.absoluteString, type: SharedAttachmentType.file)
                ],
                conversationIdentifier: nil,
                content: nil,
                speakableGroupName: nil,
                serviceName: nil,
                senderIdentifier: nil,
                imageFilePath: nil,
                subject: nil,
                recipientIdentifiers: nil
            )
        }

        if let media = sharedMedia {
            media.attachments?.forEach { $0.path = getAbsolutePath(for: $0.path) ?? $0.path }
        }
        return sharedMedia
    }

    private func handleUrls(_ urls: [URL], setInitialData: Bool) -> Bool {
        let medias = urls.filter { hasMatchingSchemePrefix(url: $0) }.compactMap { mediaFor(url: $0) }
        guard let first = medias.first else {
            latestMedia = nil
            return false
        }
        var combined = first
        let extraAttachments = medias.dropFirst().flatMap { $0.attachments ?? [] }
        if !extraAttachments.isEmpty {
            combined.attachments = (combined.attachments ?? []) + extraAttachments
        }
        latestMedia = combined
        if setInitialData { initialMedia = combined }
        eventSink?(combined.toDictionary())
        return true
    }

    private func handleUrl(url: URL?, setInitialData: Bool) -> Bool {
        guard let url = url else {
            latestMedia = nil
            return false
        }
        return handleUrls([url], setInitialData: setInitialData)
    }

    private func getAbsolutePath(for identifier: String) -> String? {
        if identifier.starts(with: "file://") {
            return identifier.replacingOccurrences(of: "file://", with: "")
        }
        return identifier
    }

    func getInitialSharedMedia(_ error: AutoreleasingUnsafeMutablePointer<FlutterError?>)
        -> SharedMedia?
    {
        let sharedMedia = initialMedia
        return sharedMedia
    }

    func recordSentMessage(
        _ media: SharedMedia?, completion: @escaping (FlutterError?) -> Void
    ) {
        // Create an INSendMessageIntent to donate an intent for a conversation.
        if let media = media {
            if #available(macOS 11.0, *) {
                let groupName = INSpeakableString(
                    spokenPhrase: media.speakableGroupName ?? "Unknown Contact")
                let sendMessageIntent = INSendMessageIntent(
                    recipients: nil, outgoingMessageType: INOutgoingMessageType.outgoingMessageText,
                    content: nil, speakableGroupName: groupName,
                    conversationIdentifier: media.conversationIdentifier,
                    serviceName: media.serviceName, sender: nil, attachments: nil)

                // Add the user's avatar to the intent. setImage(_:forParameterNamed:)
                // is iOS-only — macOS 11+ cannot attach an image to an
                // INSendMessageIntent — so the attachment is compiled for iOS
                // only and macOS donates the intent with just the group name.
                #if os(iOS)
                if let imagePath = media.imageFilePath {
                    let imageUrl = URL(fileURLWithPath: imagePath)
                    let image = INImage.init(url: imageUrl)
                    sendMessageIntent.setImage(image, forParameterNamed: \.speakableGroupName)
                }
                #endif

                // Donate the intent.
                let interaction = INInteraction(intent: sendMessageIntent, response: nil)
                interaction.donate(completion: { err in
                    if err != nil {
                        completion(FlutterError(code: "NATIVE_ERR", message: "Error: donating insendmessage intent", details: nil))
                    } else {
                        print("Successfully donated INSendMessageIntent")
                        completion(nil)
                    }
                })
            } else {
                completion(FlutterError(code: "UNSUPPORTED_PLATFORM", message: "Intent donation requires macOS 11.0", details: nil))
            }
        } else {
            completion(FlutterError(code: "NATIVE_ERR", message: "Error: decoding SharedMedia", details: nil))
        }
    }

    public func resetInitialSharedMedia(_ error: AutoreleasingUnsafeMutablePointer<FlutterError?>) {
        initialMedia = nil
    }
}

// `addApplicationDelegate:` takes `NSObject<FlutterAppLifecycleDelegate>*`, so
// the declared conformance documents the plugin's lifecycle-delegate role and
// names the protocol the open-URL hook belongs to. Note every requirement of
// that protocol is `@optional`, so conformance alone does not compiler-check the
// method names — the `@objc(handleOpenURLs:)` pin above is what fixes the
// selector.
extension ZuraffaIntentsPlugin: FlutterAppLifecycleDelegate {}

extension URL {
    var queryDictionary: [String: String]? {
        guard let query = self.query else { return nil }

        var queryStrings = [String: String]()
        for pair in query.components(separatedBy: "&") {
            // A parameter may carry no "=" at all — indexing the split
            // unconditionally crashes the host on such URLs.
            let components = pair.components(separatedBy: "=")
            guard components.count > 1 else { continue }
            let key = components[0]
            let value =
                components[1]
                .replacingOccurrences(of: "+", with: " ")
                .removingPercentEncoding ?? ""
            queryStrings[key] = value
        }
        return queryStrings
    }
}
