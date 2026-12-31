import SwiftUI
import WebKit
import UniformTypeIdentifiers

struct FlightView: View {
    @StateObject private var model = FlightModel()
    @State private var importing = false
    var body: some View {
        NavigationStack {
            FlightWebView(model: model)
                .navigationTitle("Swoop IQ")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button("Import GPS") { importing = true }
                    }
                }
                .fileImporter(isPresented: $importing,
                    allowedContentTypes: [.commaSeparatedText, .json, .xml, .data],
                    allowsMultipleSelection: true) { result in
                    switch result {
                    case .success(let urls): model.importTracks(urls)
                    case .failure(let error): model.error = error.localizedDescription
                    }
                }
                .sheet(item: $model.export) { item in ShareSheet(url: item.url) }
                .alert("Swoop IQ", isPresented: Binding(
                    get: { model.error != nil },
                    set: { if !$0 { model.error = nil } })) {
                        Button("OK") { model.error = nil }
                    } message: { Text(model.error ?? "") }
        }
        .preferredColorScheme(.dark)
    }
}

struct ExportFile: Identifiable { let id = UUID(); let url: URL }
struct ShareSheet: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: [url], applicationActivities: nil)
    }
    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

@MainActor
final class FlightModel: ObservableObject {
    @Published var error: String?
    @Published var export: ExportFile?
    weak var webView: WKWebView?
    var ready = false

    func importTracks(_ urls: [URL]) {
        guard ready, let webView else { error = "Flight lab is loading. Try importing again."; return }
        do {
            let files: [[String: String]] = try urls.map { url in
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                guard size <= 25 * 1024 * 1024 else {
                    throw NSError(domain: "SwoopIQ", code: 1,
                        userInfo: [NSLocalizedDescriptionKey: "Choose tracks smaller than 25 MB."])
                }
                return ["name": url.lastPathComponent, "data": try Data(contentsOf: url).base64EncodedString()]
            }
            let payload = String(decoding: try JSONSerialization.data(withJSONObject: files), as: UTF8.self)
            webView.evaluateJavaScript("window.swoopImport(\(payload))") { [weak self] _, error in
                if let error { self?.error = error.localizedDescription }
            }
        } catch { self.error = error.localizedDescription }
    }

    func share(text: String, name: String) {
        do {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            let url = directory.appendingPathComponent(name)
            try text.write(to: url, atomically: true, encoding: .utf8)
            export = ExportFile(url: url)
        } catch { self.error = error.localizedDescription }
    }
}

struct FlightWebView: UIViewRepresentable {
    @ObservedObject var model: FlightModel
    func makeCoordinator() -> Coordinator { Coordinator(model: model) }
    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .default()
        config.userContentController.add(context.coordinator, name: "swoop")
        if let url = Bundle.main.url(forResource: "ios-bridge", withExtension: "js", subdirectory: "Web"),
           let source = try? String(contentsOf: url) {
            config.userContentController.addUserScript(WKUserScript(source: source,
                injectionTime: .atDocumentEnd, forMainFrameOnly: true))
        }
        let webView = WKWebView(frame: .zero, configuration: config)
        model.webView = webView
        webView.navigationDelegate = context.coordinator
        webView.uiDelegate = context.coordinator
        webView.isOpaque = false
        if let url = Bundle.main.url(forResource: "index", withExtension: "html", subdirectory: "Web") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        } else { model.error = "Bundled flight lab is missing." }
        return webView
    }
    func updateUIView(_ webView: WKWebView, context: Context) {}
    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "swoop")
    }
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
        let model: FlightModel
        init(model: FlightModel) { self.model = model }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) { model.ready = true }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            model.error = error.localizedDescription
        }
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            guard let url = action.request.url else { decisionHandler(.cancel); return }
            if url.isFileURL { decisionHandler(.allow); return }
            if ["https", "http"].contains(url.scheme ?? ""), action.navigationType == .linkActivated {
                UIApplication.shared.open(url)
            }
            decisionHandler(.cancel)
        }
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, message.frameInfo.request.url?.isFileURL == true,
                  let body = message.body as? [String: String] else { return }
            switch body["action"] {
            case "session": model.share(text: body["text"] ?? "", name: "swoop-iq-session.json")
            case "report": model.share(text: body["text"] ?? "", name: "swoop-iq-landing-report.csv")
            case "print":
                guard let webView = model.webView else { return }
                let printUI = UIPrintInteractionController.shared
                printUI.printFormatter = webView.viewPrintFormatter()
                printUI.present(animated: true)
            default: break
            }
        }
        func webView(_ webView: WKWebView, runJavaScriptConfirmPanelWithMessage message: String,
                     initiatedByFrame frame: WKFrameInfo, completionHandler: @escaping (Bool) -> Void) {
            let alert = UIAlertController(title: "Swoop IQ", message: message, preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in completionHandler(false) })
            alert.addAction(UIAlertAction(title: "Remove", style: .destructive) { _ in completionHandler(true) })
            guard let root = webView.window?.rootViewController else { completionHandler(false); return }
            var presenter = root
            while let next = presenter.presentedViewController { presenter = next }
            presenter.present(alert, animated: true)
        }
    }
}
