//
//  PsychoPyTaskView.swift
//  iOS_PsychoPy
//

import SwiftUI
import MuseKit
@preconcurrency import WebKit

struct PsychoPyTask: Identifiable, Hashable {
    enum ScriptError: LocalizedError {
        case unsupportedImport

        var errorDescription: String? {
            switch self {
            case .unsupportedImport:
                "This task does not contain a supported PsychoJS import statement."
            }
        }
    }

    let url: URL

    var id: URL { url }
    var fileName: String { url.lastPathComponent }

    /// This task's JSON sidecar (`<taskName>.json`, same directory/basename as `url`), defining
    /// which data modalities to record/process, whether real-time processing and the live
    /// neurofeedback view are enabled, and the expected event names for the design matrix. Falls
    /// back to `.default` (record everything, all flags on, no expected events) if no sidecar
    /// exists for this task -- see `MuseTaskConfiguration.load(from:)`.
    var configuration: MuseTaskConfiguration {
        let sidecarURL = url.deletingPathExtension().appendingPathExtension("json")
        return MuseTaskConfiguration.load(from: sidecarURL)
    }

    func scriptForWebView() throws -> String {
        let source = try String(contentsOf: url, encoding: .utf8)
        let pattern = #"(?m)^import\s*\{\s*([^}]+?)\s*\}\s*from\s*['"]\./lib/psychojs-[^'"]+\.js['"];\s*$"#
        let expression = try NSRegularExpression(pattern: pattern)
        let range = NSRange(source.startIndex..., in: source)

        guard expression.firstMatch(in: source, range: range) != nil else {
            throw ScriptError.unsupportedImport
        }

        let convertedSource = expression.stringByReplacingMatches(
            in: source,
            range: range,
            withTemplate: "const { $1 } = window.PsychoJS;"
        )
        return "(function () {\n\(convertedSource)\n})();"
    }
}

enum PsychoPyTaskLibrary {
    static let directoryName = "PsychoPyTasks"

    static var directoryURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent(directoryName, isDirectory: true)
    }

    static func prepare() throws {
        let fileManager = FileManager.default
        guard let bundledRunner = Bundle.main.url(
            forResource: "task-runner",
            withExtension: "html",
            subdirectory: directoryName
        ) else {
            throw CocoaError(.fileNoSuchFile, userInfo: [
                NSLocalizedDescriptionKey: "The bundled PsychoPy task runner could not be found."
            ])
        }

        try fileManager.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        try copyMissingFiles(
            from: bundledRunner.deletingLastPathComponent(),
            to: directoryURL,
            fileManager: fileManager
        )
        try fileManager.createDirectory(
            at: directoryURL.appendingPathComponent("task_Data", isDirectory: true),
            withIntermediateDirectories: true
        )
    }

    static func availableTasks() throws -> [PsychoPyTask] {
        try prepare()
        let urls = try FileManager.default.contentsOfDirectory(
            at: directoryURL,
            includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles]
        )
        return urls
            .filter { $0.pathExtension.lowercased() == "js" }
            .map(PsychoPyTask.init)
            .sorted { $0.fileName.localizedStandardCompare($1.fileName) == .orderedAscending }
    }

    private static func copyMissingFiles(
        from source: URL,
        to destination: URL,
        fileManager: FileManager
    ) throws {
        for sourceURL in try fileManager.contentsOfDirectory(
            at: source,
            includingPropertiesForKeys: [.isDirectoryKey],
            options: [.skipsHiddenFiles]
        ) {
            let name = sourceURL.lastPathComponent
            guard !name.hasPrefix("~$") else { continue }
            let destinationURL = destination.appendingPathComponent(name)
            let values = try sourceURL.resourceValues(forKeys: [.isDirectoryKey])

            if values.isDirectory == true {
                try fileManager.createDirectory(
                    at: destinationURL,
                    withIntermediateDirectories: true
                )
                try copyMissingFiles(
                    from: sourceURL,
                    to: destinationURL,
                    fileManager: fileManager
                )
            } else if !fileManager.fileExists(atPath: destinationURL.path) {
                try fileManager.copyItem(at: sourceURL, to: destinationURL)
            }
        }
    }
}

struct PsychoPyTaskView: View {
    let task: PsychoPyTask
    @EnvironmentObject private var deviceManager: PsychoPyDeviceManager
    @Environment(\.dismiss) private var dismiss
    @State private var errorMessage: String?

    private var configuration: MuseTaskConfiguration { task.configuration }

    var body: some View {
        ZStack {
            Color.black
                .ignoresSafeArea()

            if configuration.enableNeuroFeedback {
                // Task on the left 2/3 of the screen, live feedback panel on the right 1/3.
                GeometryReader { geometry in
                    HStack(spacing: 0) {
                        taskContent
                            .frame(width: geometry.size.width * 2 / 3)

                        LiveNeuroFeedbackView()
                            .frame(width: geometry.size.width / 3)
                            .environmentObject(deviceManager)
                    }
                }
                .ignoresSafeArea(edges: .bottom)
            } else {
                taskContent
                    .ignoresSafeArea(edges: .bottom)
            }

            if let errorMessage {
                ContentUnavailableView(
                    "Unable to Load Task",
                    systemImage: "exclamationmark.triangle",
                    description: Text(errorMessage)
                )
                .padding()
                .background(.regularMaterial)
            }

            if deviceManager.isRecording {
                VStack {
                    HStack {
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Label("Recording \(deviceManager.connectedDeviceName ?? "device") Data", systemImage: "record.circle")
                                .font(.caption.bold())
                                .foregroundStyle(.red)
                            if let batteryPercent = deviceManager.batteryPercent {
                                Label("\(Int(batteryPercent.rounded()))%", systemImage: batteryIcon(for: batteryPercent))
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .padding(8)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
                        .padding()
                    }
                    Spacer()
                }
            }
        }
        .navigationTitle(task.fileName)
        .inlineNavigationTitleIfAvailable()
        // Use a custom back button (rather than relying solely on `.onDisappear`) so navigating
        // back from the task always stops Muse recording explicitly and immediately -- this is
        // the fix for the back button previously leaving the device streaming/recording.
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button {
                    deviceManager.stopRecording()
                    dismiss()
                } label: {
                    Label("Back", systemImage: "chevron.left")
                }
            }
        }
        .onAppear {
            // Start Muse streaming + raw-data recording for the duration of this task, gated
            // per-modality/per-feature by this task's JSON sidecar (`configuration`).
            deviceManager.startRecording(taskName: task.fileName, configuration: configuration)
        }
        .onDisappear {
            // Stop Muse streaming when the task ends (view is popped/dismissed).
            deviceManager.stopRecording()
        }
    }

    private func batteryIcon(for percent: Double) -> String {
        switch percent {
        case ..<20: return "battery.0"
        case ..<40: return "battery.25"
        case ..<60: return "battery.50"
        case ..<80: return "battery.75"
        default: return "battery.100"
        }
    }

    @ViewBuilder
    private var taskContent: some View {
        if let taskDirectory {
            PsychoPyWebView(
                taskDirectory: taskDirectory,
                task: task,
                deviceManager: deviceManager,
                errorMessage: $errorMessage
            )
        } else {
            ContentUnavailableView(
                "Unable to Start Task",
                systemImage: "exclamationmark.triangle",
                description: Text("The bundled PsychoPy task runner could not be found.")
            )
        }
    }

    private var taskDirectory: URL? {
        PsychoPyTaskLibrary.directoryURL
    }
}

/// Shared naming for the WKWebView <-> native bridge used by the SBU_MUSE_Extension PsychoJS
/// plugin's `window.sbuMuse.markStart/markEnd/markDuration/startMuse/stopMuse(...)` helpers
/// (`window.webkit.messageHandlers.museMarker.postMessage({label, kind, duration, tPerf})`) to
/// send task event marks (and StartMUSE/StopMUSE acquisition-gating signals) to
/// `PsychoPyDeviceManager.recordEvent(label:type:)`.
private enum MuseBridge {
    static let messageHandlerName = "museMarker"

    /// Parses a `{label, kind, duration}` message body from the JS bridge into a
    /// `(label, MuseEventMarkType)` pair, or `nil` if `label` is missing/not a string.
    static func parse(_ body: Any?) -> (label: String, type: MuseEventMarkType)? {
        guard let dict = body as? [String: Any], let label = dict["label"] as? String else { return nil }
        let kind = dict["kind"] as? String
        let duration = dict["duration"] as? Double
        return (label, MuseEventMarkType.fromBridgePayload(kind: kind, duration: duration))
    }
}

/// Where PsychoJS's own end-of-task data/log files land.
///
/// When a PsychoJS task isn't connected to a Pavlovia server, `ExperimentHandler.save()` (and
/// the logging module) call PsychoJS's internal `offerDataForDownload()`, which creates a Blob
/// URL and simulates a click on a `<a download>` element -- the same mechanism a desktop browser
/// uses to save a file. Since iOS 14.5 / macOS 11.3, WKWebView turns that click into a proper
/// `WKDownload` (see the `decidePolicyFor`/`didBecome download:` handling below), which the
/// Coordinators intercept and redirect here instead of silently discarding it.
private enum PsychoPyLogStorage {
    static func directory() -> URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let dir = docs.appendingPathComponent("PsychoPyLogs", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    /// Appends a numeric suffix if `suggestedFilename` already exists, so PsychoJS re-saving the
    /// same experiment name doesn't silently overwrite an earlier run's results.
    static func uniqueDestination(for suggestedFilename: String) -> URL {
        let dir = directory()
        let safeFilename = (suggestedFilename as NSString).lastPathComponent
        var candidate = dir.appendingPathComponent(safeFilename)
        guard FileManager.default.fileExists(atPath: candidate.path) else { return candidate }

        let ext = (safeFilename as NSString).pathExtension
        let base = (safeFilename as NSString).deletingPathExtension
        var counter = 1
        repeat {
            let name = ext.isEmpty ? "\(base)_\(counter)" : "\(base)_\(counter).\(ext)"
            candidate = dir.appendingPathComponent(name)
            counter += 1
        } while FileManager.default.fileExists(atPath: candidate.path)
        return candidate
    }
}

private final class TaskResourceSchemeHandler: NSObject, WKURLSchemeHandler {
    static let scheme = "psychopy-task"

    private let rootDirectory: URL

    init(rootDirectory: URL) {
        self.rootDirectory = rootDirectory.standardizedFileURL
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        guard let requestURL = urlSchemeTask.request.url,
              let relativePath = requestURL.path.removingPercentEncoding
        else {
            urlSchemeTask.didFailWithError(URLError(.badURL))
            return
        }

        let requestedURL = rootDirectory
            .appendingPathComponent(String(relativePath.drop(while: { $0 == "/" })))
            .standardizedFileURL
        let rootPath = rootDirectory.path.hasSuffix("/")
            ? rootDirectory.path
            : rootDirectory.path + "/"

        guard requestedURL.path.hasPrefix(rootPath) else {
            urlSchemeTask.didFailWithError(URLError(.noPermissionsToReadFile))
            return
        }

        do {
            let data = try Data(contentsOf: requestedURL, options: .mappedIfSafe)
            guard let response = HTTPURLResponse(
                url: requestURL,
                statusCode: 200,
                httpVersion: "HTTP/1.1",
                headerFields: [
                    "Content-Type": mimeType(for: requestedURL.pathExtension),
                    "Content-Length": String(data.count),
                    "Cache-Control": "no-cache"
                ]
            ) else {
                throw URLError(.badServerResponse)
            }

            urlSchemeTask.didReceive(response)
            urlSchemeTask.didReceive(data)
            urlSchemeTask.didFinish()
        } catch {
            urlSchemeTask.didFailWithError(error)
        }
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {}

    private func mimeType(for fileExtension: String) -> String {
        switch fileExtension.lowercased() {
        case "html":
            "text/html"
        case "js":
            "text/javascript"
        case "css":
            "text/css"
        case "png":
            "image/png"
        case "jpg", "jpeg":
            "image/jpeg"
        case "gif":
            "image/gif"
        case "svg":
            "image/svg+xml"
        case "csv":
            "text/csv"
        case "json":
            "application/json"
        case "xlsx":
            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        case "xls":
            "application/vnd.ms-excel"
        case "wav":
            "audio/wav"
        case "mp3":
            "audio/mpeg"
        case "mp4":
            "video/mp4"
        case "webm":
            "video/webm"
        default:
            "application/octet-stream"
        }
    }
}

#if canImport(UIKit)
private struct PsychoPyWebView: UIViewRepresentable {
    let taskDirectory: URL
    let task: PsychoPyTask
    let deviceManager: PsychoPyDeviceManager
    @Binding var errorMessage: String?

    func makeCoordinator() -> Coordinator {
        Coordinator(deviceManager: deviceManager, errorMessage: $errorMessage)
    }

    func makeUIView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.setURLSchemeHandler(
            TaskResourceSchemeHandler(rootDirectory: taskDirectory),
            forURLScheme: TaskResourceSchemeHandler.scheme
        )
        // Bridge for the SBU_MUSE_Extension PsychoJS plugin: tasks call
        // `window.webkit.messageHandlers.museMarker.postMessage(...)` to place an event mark,
        // which the Coordinator below forwards to the selected device manager.
        configuration.userContentController.add(context.coordinator, name: MuseBridge.messageHandlerName)
        do {
            let taskScript = try task.scriptForWebView()
            configuration.userContentController.addUserScript(
                WKUserScript(
                    source: taskScript,
                    injectionTime: .atDocumentEnd,
                    forMainFrameOnly: true
                )
            )
        } catch {
            DispatchQueue.main.async {
                errorMessage = error.localizedDescription
            }
        }

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.load(
            URLRequest(
                url: URL(string: "\(TaskResourceSchemeHandler.scheme)://bundle/task-runner.html")!
            )
        )
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {}

    static func dismantleUIView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(
            forName: MuseBridge.messageHandlerName
        )
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler, WKDownloadDelegate {
        private let deviceManager: PsychoPyDeviceManager
        @Binding private var errorMessage: String?

        init(deviceManager: PsychoPyDeviceManager, errorMessage: Binding<String?>) {
            self.deviceManager = deviceManager
            _errorMessage = errorMessage
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation?,
            withError error: Error
        ) {
            errorMessage = error.localizedDescription
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation?,
            withError error: Error
        ) {
            errorMessage = error.localizedDescription
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == MuseBridge.messageHandlerName,
                  let (label, type) = MuseBridge.parse(message.body)
            else { return }
            deviceManager.recordEvent(label: label, type: type)
        }

        // MARK: PsychoJS end-of-task file downloads
        //
        // Without a Pavlovia server, PsychoJS "downloads" results/log files by clicking a
        // `<a download>` blob: URL, which WKWebView surfaces as a `WKDownload` once we opt in
        // below. We redirect those downloads into `PsychoPyLogStorage`'s Documents subfolder so
        // they show up in Finder/the Files app/iTunes alongside the Muse recordings.

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            decisionHandler(navigationAction.shouldPerformDownload ? .download : .allow)
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func download(
            _ download: WKDownload,
            decideDestinationUsing response: URLResponse,
            suggestedFilename: String,
            completionHandler: @escaping (URL?) -> Void
        ) {
            completionHandler(PsychoPyLogStorage.uniqueDestination(for: suggestedFilename))
        }

        func downloadDidFinish(_ download: WKDownload) {}

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            DispatchQueue.main.async { [weak self] in
                self?.errorMessage = "Failed to save PsychoJS output file: \(error.localizedDescription)"
            }
        }
    }
}
#elseif canImport(AppKit)
private struct PsychoPyWebView: NSViewRepresentable {
    let taskDirectory: URL
    let task: PsychoPyTask
    let deviceManager: PsychoPyDeviceManager
    @Binding var errorMessage: String?

    func makeCoordinator() -> Coordinator {
        Coordinator(deviceManager: deviceManager, errorMessage: $errorMessage)
    }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = true
        configuration.setURLSchemeHandler(
            TaskResourceSchemeHandler(rootDirectory: taskDirectory),
            forURLScheme: TaskResourceSchemeHandler.scheme
        )
        // Bridge for the SBU_MUSE_Extension PsychoJS plugin (see the iOS variant above for details).
        configuration.userContentController.add(context.coordinator, name: MuseBridge.messageHandlerName)
        do {
            let taskScript = try task.scriptForWebView()
            configuration.userContentController.addUserScript(
                WKUserScript(
                    source: taskScript,
                    injectionTime: .atDocumentEnd,
                    forMainFrameOnly: true
                )
            )
        } catch {
            DispatchQueue.main.async {
                errorMessage = error.localizedDescription
            }
        }

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.setValue(false, forKey: "drawsBackground")
        webView.load(
            URLRequest(
                url: URL(string: "\(TaskResourceSchemeHandler.scheme)://bundle/task-runner.html")!
            )
        )
        return webView
    }

    func updateNSView(_ webView: WKWebView, context: Context) {}

    static func dismantleNSView(_ webView: WKWebView, coordinator: Coordinator) {
        webView.configuration.userContentController.removeScriptMessageHandler(
            forName: MuseBridge.messageHandlerName
        )
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler, WKDownloadDelegate {
        private let deviceManager: PsychoPyDeviceManager
        @Binding private var errorMessage: String?

        init(deviceManager: PsychoPyDeviceManager, errorMessage: Binding<String?>) {
            self.deviceManager = deviceManager
            _errorMessage = errorMessage
        }

        func webView(
            _ webView: WKWebView,
            didFailProvisionalNavigation navigation: WKNavigation?,
            withError error: Error
        ) {
            errorMessage = error.localizedDescription
        }

        func webView(
            _ webView: WKWebView,
            didFail navigation: WKNavigation?,
            withError error: Error
        ) {
            errorMessage = error.localizedDescription
        }

        func userContentController(
            _ userContentController: WKUserContentController,
            didReceive message: WKScriptMessage
        ) {
            guard message.name == MuseBridge.messageHandlerName,
                  let (label, type) = MuseBridge.parse(message.body)
            else { return }
            deviceManager.recordEvent(label: label, type: type)
        }

        // MARK: PsychoJS end-of-task file downloads (see the iOS variant above for details).

        func webView(
            _ webView: WKWebView,
            decidePolicyFor navigationAction: WKNavigationAction,
            decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
        ) {
            decisionHandler(navigationAction.shouldPerformDownload ? .download : .allow)
        }

        func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
            download.delegate = self
        }

        func download(
            _ download: WKDownload,
            decideDestinationUsing response: URLResponse,
            suggestedFilename: String,
            completionHandler: @escaping (URL?) -> Void
        ) {
            completionHandler(PsychoPyLogStorage.uniqueDestination(for: suggestedFilename))
        }

        func downloadDidFinish(_ download: WKDownload) {}

        func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
            DispatchQueue.main.async { [weak self] in
                self?.errorMessage = "Failed to save PsychoJS output file: \(error.localizedDescription)"
            }
        }
    }
}
#endif
