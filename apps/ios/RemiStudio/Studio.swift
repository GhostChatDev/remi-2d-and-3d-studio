import SwiftUI
import WebKit

#if os(iOS)
struct StudioView: UIViewRepresentable {
    func makeUIView(context: Context) -> WKWebView { Studio.shared.view }
    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
#else
struct StudioView: NSViewRepresentable {
    func makeNSView(context: Context) -> WKWebView { Studio.shared.view }
    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
#endif

// The one web view of the app, and everything the page may ask for: keeping a second copy of the games, and saving a file.
@MainActor
final class Studio: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandlerWithReply {
    static let shared = Studio()

    private(set) lazy var view: WKWebView = make()
    private let pages = Pages()
    private var falls: [Date] = []
    private let copy = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("games.json")

    private func make() -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default() // the page's own shelf stays between two starts
        config.setURLSchemeHandler(pages, forURLScheme: Pages.scheme)
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.addScriptMessageHandler(self, contentWorld: .page, name: "remi")
        config.userContentController.addUserScript(WKUserScript(source: bridge(), injectionTime: .atDocumentStart, forMainFrameOnly: true))
        #if os(iOS)
        config.allowsInlineMediaPlayback = true
        #else
        config.preferences.isElementFullscreenEnabled = true // Play fills the screen of a Mac. On an iPhone the app does already
        #endif
        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = self
        view.uiDelegate = self
        view.allowsLinkPreview = false
        #if os(iOS)
        view.scrollView.contentInsetAdjustmentBehavior = .never
        view.scrollView.bounces = false
        view.isOpaque = false // no white flash before the page is there
        view.backgroundColor = UIColor(named: "LaunchBackground")
        #endif
        #if DEBUG
        view.isInspectable = true
        #endif
        view.load(URLRequest(url: Pages.home))
        return view
    }

    private func bridge() -> String {
        guard let url = Bundle.main.url(forResource: "Bridge", withExtension: "js"), let code = try? String(contentsOf: url, encoding: .utf8) else { return "" }
        // What lies in the file was written by keep() below. It goes in only if it still is what JSON reads.
        guard let data = try? Data(contentsOf: copy), (try? JSONSerialization.jsonObject(with: data)) is [String: Any], let text = String(data: data, encoding: .utf8) else { return code }
        return code.replacingOccurrences(of: "/*KEPT*/null", with: text)
    }

    // MARK: the menu of the Mac

    func press(_ id: String) { view.evaluateJavaScript("document.getElementById('\(id)').click()", completionHandler: nil) }
    func open(_ tool: String) { view.evaluateJavaScript("Remi.app.open('\(tool)')", completionHandler: nil) }

    // MARK: what the page asks for

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage, replyHandler: @escaping @MainActor @Sendable (Any?, String?) -> Void) {
        guard message.frameInfo.isMainFrame, message.frameInfo.securityOrigin.protocol == Pages.scheme, let ask = message.body as? [String: Any], let text = ask["text"] as? String else { return replyHandler(nil, "not understood") }
        do {
            switch ask["does"] as? String {
            case "keep":
                try FileManager.default.createDirectory(at: copy.deletingLastPathComponent(), withIntermediateDirectories: true)
                try Data(text.utf8).write(to: copy, options: .atomic)
            case "piece":
                guard let id = ask["id"] as? String, id.allSatisfy({ $0.isLetter || $0.isNumber }), let name = ask["name"] as? String, let bytes = Data(base64Encoded: text) else { return replyHandler(nil, "not understood") }
                let folder = FileManager.default.temporaryDirectory.appendingPathComponent("save-" + id, isDirectory: true)
                let file = folder.appendingPathComponent((name as NSString).lastPathComponent)
                if !FileManager.default.fileExists(atPath: file.path) {
                    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                    try Data().write(to: file)
                }
                let pen = try FileHandle(forWritingTo: file)
                defer { try? pen.close() }
                _ = try pen.seekToEnd()
                try pen.write(contentsOf: bytes)
                if ask["last"] as? Bool == true { hand(over: file) }
            default:
                return replyHandler(nil, "not understood")
            }
            replyHandler(true, nil)
        } catch {
            if ask["does"] as? String == "piece" { tell("The file could not be saved. Is there room left on this device?") }
            replyHandler(nil, error.localizedDescription)
        }
    }

    #if os(iOS)
    /// The share sheet: Save to Files, AirDrop, a message to a friend.
    private func hand(over file: URL) {
        let sheet = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        sheet.completionWithItemsHandler = { _, _, _, _ in try? FileManager.default.removeItem(at: file.deletingLastPathComponent()) }
        if let from = sheet.popoverPresentationController { // an iPad shows it as a bubble, and that has to point at something
            from.sourceView = view
            from.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
            from.permittedArrowDirections = []
        }
        show(sheet)
    }

    private func tell(_ words: String) {
        let box = UIAlertController(title: nil, message: words, preferredStyle: .alert)
        box.addAction(UIAlertAction(title: "OK", style: .default))
        show(box)
    }

    private func show(_ sheet: UIViewController) {
        guard var top = view.window?.rootViewController else { return }
        while let next = top.presentedViewController { top = next }
        top.present(sheet, animated: true)
    }

    private func outside(_ url: URL) { UIApplication.shared.open(url) }
    #else
    private func hand(over file: URL) {
        guard let window = view.window else { return }
        let panel = NSSavePanel()
        panel.nameFieldStringValue = file.lastPathComponent
        panel.beginSheetModal(for: window) { answer in
            if answer == .OK, let to = panel.url {
                try? FileManager.default.removeItem(at: to) // the panel has asked already whether it may be replaced
                do { try FileManager.default.copyItem(at: file, to: to) } catch { self.tell("The file could not be saved there. Try another place.") }
            }
            try? FileManager.default.removeItem(at: file.deletingLastPathComponent())
        }
    }

    private func tell(_ words: String) {
        let box = NSAlert()
        box.messageText = words
        box.runModal()
    }

    private func outside(_ url: URL) { NSWorkspace.shared.open(url) }

    // "Open a file" in the page. An iPhone shows its own chooser by itself, a Mac waits for the app to do it.
    func webView(_ webView: WKWebView, runOpenPanelWith parameters: WKOpenPanelParameters, initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping @MainActor @Sendable ([URL]?) -> Void) {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        panel.begin { answer in completionHandler(answer == .OK ? panel.urls : nil) }
    }
    #endif

    // MARK: where the page may go

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping @MainActor @Sendable (WKNavigationActionPolicy) -> Void) {
        guard let url = navigationAction.request.url else { return decisionHandler(.cancel) }
        if url.scheme == Pages.scheme || url.scheme == "about" { return decisionHandler(.allow) }
        if url.scheme == "https" { outside(url) }
        decisionHandler(.cancel)
    }

    // Links that want a window of their own (Ghost Code) open in the browser.
    func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration, for navigationAction: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
        if let url = navigationAction.request.url, url.scheme == "https" { outside(url) }
        return nil
    }

    // MARK: when there is little memory

    /// iOS asks for room: what WebKit only holds to be quicker goes away. The games are on the disk.
    func lighten() { view.configuration.websiteDataStore.removeData(ofTypes: [WKWebsiteDataTypeMemoryCache], modifiedSince: .distantPast) {} }

    /// The system has ended the page, mostly while the app was in the background: it comes again by itself. After three times in a minute it says so instead.
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        let now = Date()
        falls = falls.filter { now.timeIntervalSince($0) < 60 } + [now]
        if falls.count == 3 { tell("Remi runs out of memory here. Your games are safe. Close other apps, then open Remi Studio again.") }
        if falls.count < 3 { webView.load(URLRequest(url: Pages.home)) }
    }
}
