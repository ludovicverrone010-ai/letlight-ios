import SwiftUI
import WebKit

// Shows the Letlight screens (the files in the Web folder) and passes
// "pick apps", "block" and "unblock" from the screens to the Blocker.
struct WebView: UIViewRepresentable {
    let blocker: Blocker

    func makeCoordinator() -> Coordinator {
        Coordinator(blocker: blocker)
    }

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.setURLSchemeHandler(LocalFiles(), forURLScheme: "letlight")
        config.userContentController.add(context.coordinator, name: "letlight")

        let web = WKWebView(frame: .zero, configuration: config)
        web.isOpaque = false
        web.backgroundColor = .clear
        web.scrollView.backgroundColor = .clear
        web.scrollView.bounces = false
        web.scrollView.contentInsetAdjustmentBehavior = .never
        if #available(iOS 16.4, *) {
            web.isInspectable = true
        }
        blocker.webView = web
        web.load(URLRequest(url: URL(string: "letlight://app/index.html")!))
        return web
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    final class Coordinator: NSObject, WKScriptMessageHandler {
        let blocker: Blocker

        init(blocker: Blocker) {
            self.blocker = blocker
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            guard let body = message.body as? [String: Any],
                  let cmd = body["cmd"] as? String else { return }
            let minutes = (body["minutes"] as? NSNumber)?.intValue ?? 30
            let blocker = self.blocker
            Task { @MainActor in
                switch cmd {
                case "status": blocker.sendStatus()
                case "pick": blocker.pickApps()
                case "block": blocker.block(minutes: minutes)
                case "unblock": blocker.unblock()
                default: break
                }
            }
        }
    }
}

// Serves the bundled Web folder at letlight://app/ so saved data (localStorage) keeps working.
final class LocalFiles: NSObject, WKURLSchemeHandler {
    private let types = [
        "html": "text/html; charset=utf-8",
        "js": "text/javascript",
        "css": "text/css",
        "png": "image/png",
        "svg": "image/svg+xml",
        "json": "application/json",
        "webmanifest": "application/manifest+json"
    ]

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let url = urlSchemeTask.request.url,
              let root = Bundle.main.url(forResource: "Web", withExtension: nil) else {
            urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        var path = url.path
        if path.isEmpty || path == "/" { path = "/index.html" }
        let file = root.appendingPathComponent(String(path.dropFirst()))
        guard let data = try? Data(contentsOf: file) else {
            urlSchemeTask.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        let mime = types[file.pathExtension.lowercased()] ?? "application/octet-stream"
        let response = HTTPURLResponse(
            url: url,
            statusCode: 200,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": mime, "Content-Length": String(data.count)]
        )!
        urlSchemeTask.didReceive(response)
        urlSchemeTask.didReceive(data)
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}
}
