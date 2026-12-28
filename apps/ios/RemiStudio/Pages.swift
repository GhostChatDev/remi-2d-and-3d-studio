import Foundation
import WebKit

// The files of the page, out of the app, under an address of their own. "localhost" matters: WebKit gives sound and storage only to a page that it
// takes for a safe one. All calls to a task come on the main thread, and none after WebKit has said stop: that would end the app.
@MainActor
final class Pages: NSObject, WKURLSchemeHandler {
    static let scheme = "remi-studio"
    static let home = URL(string: "remi-studio://localhost/index.html")!

    private static let folder = Bundle.main.resourceURL!.appendingPathComponent("page", isDirectory: true).standardizedFileURL
    private static let types = [
        "html": "text/html; charset=utf-8", "js": "text/javascript; charset=utf-8", "css": "text/css; charset=utf-8", "json": "application/json",
        "svg": "image/svg+xml", "png": "image/png", "jpg": "image/jpeg", "webp": "image/webp", "mp4": "video/mp4", "woff2": "font/woff2", "txt": "text/plain; charset=utf-8", "zip": "application/zip",
    ]
    private var going: Set<ObjectIdentifier> = []

    func webView(_ webView: WKWebView, start urlSchemeTask: any WKURLSchemeTask) {
        let id = ObjectIdentifier(urlSchemeTask as AnyObject)
        let url = urlSchemeTask.request.url ?? Self.home
        let file = Self.folder.appendingPathComponent(url.path).standardizedFileURL
        going.insert(id)
        Task {
            let inside = file.path.hasPrefix(Self.folder.path + "/")
            let data = inside ? await Task.detached { try? Data(contentsOf: file) }.value : nil // the engine and the game are some MB: not on the main thread
            guard going.remove(id) != nil else { return }
            let type = Self.types[file.pathExtension] ?? "application/octet-stream"
            let head = ["Content-Type": type, "Content-Length": String(data?.count ?? 0), "Cache-Control": "no-cache"]
            guard let answer = HTTPURLResponse(url: url, statusCode: data == nil ? 404 : 200, httpVersion: "HTTP/1.1", headerFields: head) else { return }
            urlSchemeTask.didReceive(answer)
            urlSchemeTask.didReceive(data ?? Data())
            urlSchemeTask.didFinish()
        }
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: any WKURLSchemeTask) {
        going.remove(ObjectIdentifier(urlSchemeTask as AnyObject))
    }
}
