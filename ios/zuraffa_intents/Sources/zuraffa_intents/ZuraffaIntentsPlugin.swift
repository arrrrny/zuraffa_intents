import Flutter
import Intents
import Photos
import UIKit
import zuraffa_intents_models

public class ZuraffaIntentsPlugin: NSObject, FlutterPlugin, FlutterStreamHandler,
    ZuraffaIntentsApi, FlutterSceneLifeCycleDelegate
{

    static let kEventsChannel = "dev.zuraffa.zuraffa_intents/sharedMediaStream"

    private var customSchemePrefix = "ShareMedia"

    private var initialMedia: SharedMedia? = nil
    private var latestMedia: SharedMedia? = nil

    private var eventSink: FlutterEventSink? = nil

    // Singleton is required for calling functions directly from AppDelegate
    // - it is required if the developer is using also another library, which requires to call "application(_:open:options:)"
    // -> see Example app
    public static let instance = ZuraffaIntentsPlugin()

    public static func register(with registrar: FlutterPluginRegistrar) {
        let messenger: FlutterBinaryMessenger = registrar.messenger()
        let api: ZuraffaIntentsApi & NSObjectProtocol = instance
        ZuraffaIntentsApiSetup(messenger, api)

        let eventsChannel = FlutterEventChannel(name: kEventsChannel, binaryMessenger: messenger)
        eventsChannel.setStreamHandler(instance)

        // Register as both application and scene delegate
        registrar.addApplicationDelegate(instance)
        if #available(iOS 13.0, *) {
            registrar.addSceneDelegate(instance)
        }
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

    // By Adding bundle id to prefix, we'll ensure that the correct application will be openned
    // - found the issue while developing multiple applications using this library, after "application(_:open:options:)" is called, the first app using this librabry (first app by bundle id alphabetically) is opened
    public func hasMatchingSchemePrefix(url: URL?) -> Bool {
        guard let url = url else { return false }
        if let appDomain = Bundle.main.bundleIdentifier,
           url.absoluteString.hasPrefix("\(customSchemePrefix)-\(appDomain)") { return true }
        return isContainerFileURL(url)
    }

    // A file:// URL is a share only when it points inside this plugin's App
    // Group container — that is where ShareIntentIosViewController.getNewFileUrl
    // writes. Any other file:// URL (routed by another plugin or a
    // document-open flow) must fall through to the other handlers instead of
    // being swallowed as a share (#78).
    private func isContainerFileURL(_ url: URL) -> Bool {
        guard url.isFileURL else { return false }
        let appGroupId = (Bundle.main.object(forInfoDictionaryKey: "AppGroupId") as? String)
            ?? "group.\(Bundle.main.bundleIdentifier!)"
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroupId) else { return false }
        return url.path.hasPrefix(container.path)
    }

    // This is the function called on app startup with a shared link if the app had been closed already.
    // It is called as the launch process is finishing and the app is almost ready to run.
    // If the URL includes the module's ShareMedia prefix, then we process the URL and return true if we know how to handle that kind of URL or false if the app is not able to.
    // If the URL does not include the module's prefix, we must return true since while our module cannot handle the link, other modules might be and returning false can prevent
    // them from getting the chance to.
    // Reference: https://developer.apple.com/documentation/uikit/uiapplicationdelegate/1622921-application
    public func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [AnyHashable: Any] = [:]
    ) -> Bool {
        if let url = launchOptions[UIApplication.LaunchOptionsKey.url] as? URL {
            if hasMatchingSchemePrefix(url: url) {
                return handleUrl(url: url, setInitialData: true)
            }
            return true
        } else if let activityDictionary = launchOptions[
            UIApplication.LaunchOptionsKey.userActivityDictionary] as? [AnyHashable: Any]
        {
            // Handle multiple URLs shared in
            for key in activityDictionary.keys {
                if let userActivity = activityDictionary[key] as? NSUserActivity {
                    if let url = userActivity.webpageURL {
                        if hasMatchingSchemePrefix(url: url) {
                            return handleUrl(url: url, setInitialData: true)
                        }
                        return true
                    }
                }
            }
        }
        return true
    }

    // This is the function called on resuming the app from a shared link.
    // It handles requests to open a resource by a specified URL. Returning true means that it was handled successfully, false means the attempt to open the resource failed.
    // If the URL includes the module's ShareMedia prefix, then we process the URL and return true if we know how to handle that kind of URL or false if we are not able to.
    // If the URL does not include the module's prefix, then we return false to indicate our module's attempt to open the resource failed and others should be allowed to.
    // Reference: https://developer.apple.com/documentation/uikit/uiapplicationdelegate/1623112-application
    public func application(
        _ application: UIApplication, open url: URL,
        options: [UIApplication.OpenURLOptionsKey: Any] = [:]
    ) -> Bool {
        if hasMatchingSchemePrefix(url: url) {
            return handleUrl(url: url, setInitialData: false)
        }
        return false
    }

    // This function is called by other modules like Firebase DeepLinks.
    // It tells the delegate that data for continuing an activity is available. Returning true means that our module handled the activity and that others do not have to. Returning false tells
    // iOS that our app did not handle the activity.
    // If the URL includes the module's ShareMedia prefix, then we process the URL and return true if we know how to handle that kind of URL or false if we are not able to.
    // If the URL does not include the module's prefix, then we must return false to indicate that this module did not handle the prefix and that other modules should try to.
    // Reference: https://developer.apple.com/documentation/uikit/uiapplicationdelegate/1623072-application
    public func application(
        _ application: UIApplication, continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([Any]) -> Void
    ) -> Bool {
        if let url = userActivity.webpageURL {
            if hasMatchingSchemePrefix(url: url) {
                return handleUrl(url: url, setInitialData: true)
            }
        }
        return false
    }

    // MARK: - UISceneDelegate methods for iOS 13+

    // This is called when a scene is asked to open a URL (iOS 13+)
    // It replaces application(_:open:options:) for scene-based apps
    // Reference: https://developer.apple.com/documentation/uikit/uiscenedelegate/3238059-scene
    @available(iOS 13.0, *)
    public func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) -> Bool
    {
        for context in URLContexts {
            let url = context.url
            if hasMatchingSchemePrefix(url: url) {
                return handleUrl(url: url, setInitialData: false)
            }
        }
        return false
    }

    // This is called when a scene continues a user activity (iOS 13+)
    // It replaces application(_:continue:restorationHandler:) for scene-based apps
    // Reference: https://developer.apple.com/documentation/uikit/uiscenedelegate/3238055-scene
    @available(iOS 13.0, *)
    public func scene(_ scene: UIScene, continue userActivity: NSUserActivity) -> Bool {
        if let url = userActivity.webpageURL {
            if hasMatchingSchemePrefix(url: url) {
                return handleUrl(url: url, setInitialData: true)
            }
        }
        return false
    }

    // This is called during scene connection to handle initial URLs (iOS 13+)
    // Replaces didFinishLaunchingWithOptions for scene-based launches
    // Reference: https://developer.apple.com/documentation/uikit/uiscenedelegate/3197914-scene
    @available(iOS 13.0, *)
    public func scene(
        _ scene: UIScene, willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions?
    ) -> Bool {
        var handled = false
        if let urlContext = connectionOptions?.urlContexts.first {
            let url = urlContext.url
            if hasMatchingSchemePrefix(url: url) {
                handled = handleUrl(url: url, setInitialData: true)
            }
        }

        if let userActivity = connectionOptions?.userActivities.first {
            if let url = userActivity.webpageURL {
                if hasMatchingSchemePrefix(url: url) {
                    handled = handleUrl(url: url, setInitialData: true) || handled
                }
            }
        }
        return handled
    }

    private func handleUrl(url: URL?, setInitialData: Bool) -> Bool {
        if let url = url {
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
                    ], conversationIdentifier: nil, content: nil, speakableGroupName: nil,
                    serviceName: nil, senderIdentifier: nil, imageFilePath: nil, subject: nil,
                    recipientIdentifiers: nil)
            }

            if let media = sharedMedia {
                // Publish the media before its paths are resolved. SharedMedia
                // and SharedAttachment are reference types (classes), so the
                // background asset resolution below mutates this same instance
                // and a later getInitialSharedMedia read observes the paths.
                latestMedia = media
                if setInitialData {
                    initialMedia = media
                }

                let localPaths = media.attachments?.map { $0.path } ?? []
                let needsAsset = localPaths.contains { !isLocalPath($0) }

                if needsAsset {
                    // A PHAsset identifier needs requestContentEditingInput
                    // with iCloud network access, which can take seconds to
                    // minutes. Never run that blocking fetch on the main
                    // thread: resolve off the main queue, then deliver the
                    // event on the main queue.
                    DispatchQueue.global(qos: .userInitiated).async {
                        media.attachments?.forEach {
                            $0.path = self.getAbsolutePath(for: $0.path) ?? $0.path
                        }
                        DispatchQueue.main.async {
                            self.eventSink?(media.toDictionary())
                        }
                    }
                } else {
                    // Already-local paths resolve synchronously (file:// prefix
                    // stripping only) and cannot block on the network.
                    media.attachments?.forEach {
                        $0.path = getAbsolutePath(for: $0.path) ?? $0.path
                    }
                    eventSink?(media.toDictionary())
                }

                return true
            }
        }
        latestMedia = nil
        return false
    }

    /// Returns whether `identifier` is already a local filesystem path that
    /// `getAbsolutePath(for:)` resolves without a PHAsset fetch. The prefixes
    /// mirror the synchronous fast path in `getAbsolutePath(for:)`.
    private func isLocalPath(_ identifier: String) -> Bool {
        identifier.starts(with: "file://") || identifier.starts(with: "/var/mobile/Media")
            || identifier.starts(with: "/private/var/mobile")
    }

    private func getAbsolutePath(for identifier: String) -> String? {
        if identifier.starts(with: "file://") || identifier.starts(with: "/var/mobile/Media")
            || identifier.starts(with: "/private/var/mobile")
        {
            return identifier.replacingOccurrences(of: "file://", with: "")
        }
        let phAsset = PHAsset.fetchAssets(withLocalIdentifiers: [identifier], options: .none)
            .firstObject
        if phAsset == nil {
            return nil
        }
        let (url, _) = getFullSizeImageURLAndOrientation(for: phAsset!)
        return url
    }

    private func getFullSizeImageURLAndOrientation(for asset: PHAsset) -> (String?, Int) {
        // This blocks the calling thread on a semaphore until the
        // content-editing request completes, including possible iCloud
        // network access. It must never run on the main thread; handleUrl
        // invokes this path from a background queue for asset identifiers.
        dispatchPrecondition(condition: .notOnQueue(.main))
        var url: String? = nil
        var orientation: Int = 0
        let semaphore = DispatchSemaphore(value: 0)
        let options2 = PHContentEditingInputRequestOptions()
        options2.isNetworkAccessAllowed = true
        asset.requestContentEditingInput(with: options2) { (input, info) in
            orientation = Int(input?.fullSizeImageOrientation ?? 0)
            url = input?.fullSizeImageURL?.path
            semaphore.signal()
        }
        semaphore.wait()
        return (url, orientation)
    }

    /// Returns the media captured at launch, if any.
    ///
    /// PHAsset-backed attachment paths are resolved asynchronously off the
    /// main thread (see `handleUrl`): `initialMedia` is published first with
    /// the asset local identifier as its `path`, then the same
    /// `SharedMedia`/`SharedAttachment` class instances are mutated in place
    /// once the content-editing input fetch finishes. An early read can
    /// therefore observe the unresolved identifier; a read after the
    /// background resolution (and the corresponding stream event) observes
    /// the resolved file path.
    func getInitialSharedMedia(_ error: AutoreleasingUnsafeMutablePointer<FlutterError?>)
        -> SharedMedia?
    {
        let sharedMedia = initialMedia
        return sharedMedia
    }

    func recordSentMessage(
        _ media: SharedMedia?, completion: @escaping (FlutterError?) -> Void
    ) {
        // Create an INSendMessageIntent to donate an intent for a conversation with Juan Chavez.
        if let media = media {
            if #available(iOS 14.0, *) {
                let groupName = INSpeakableString(
                    spokenPhrase: media.speakableGroupName ?? "Unknown Contact")
                let sendMessageIntent = INSendMessageIntent(
                    recipients: nil, outgoingMessageType: INOutgoingMessageType.outgoingMessageText,
                    content: nil, speakableGroupName: groupName,
                    conversationIdentifier: media.conversationIdentifier,
                    serviceName: media.serviceName, sender: nil, attachments: nil)

                // Add the user's avatar to the intent.
                if let imagePath = media.imageFilePath {
                    let imageUrl = URL(fileURLWithPath: imagePath)
                    let image = INImage.init(url: imageUrl)
                    sendMessageIntent.setImage(image, forParameterNamed: \.speakableGroupName)
                }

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
            }
        } else {
            completion(FlutterError(code: "NATIVE_ERR", message: "Error: decoding SharedMedia", details: nil))
        }
    }

    public func resetInitialSharedMedia(_ error: AutoreleasingUnsafeMutablePointer<FlutterError?>) {
        initialMedia = nil
    }
}

extension URL {
    var queryDictionary: [String: String]? {
        guard let query = self.query else { return nil }

        var queryStrings = [String: String]()
        for pair in query.components(separatedBy: "&") {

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
