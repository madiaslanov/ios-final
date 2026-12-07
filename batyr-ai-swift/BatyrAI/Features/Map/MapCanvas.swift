import SwiftUI
import UIKit
import WebKit

struct MapCanvas: UIViewRepresentable {
    let theme: CharacterTheme
    let language: AppLanguage
    let onSelect: (String) -> Void
    let onHeight: (CGFloat) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onSelect: onSelect)
    }

    func makeUIView(context: Context) -> WKWebView {
        let contentController = WKUserContentController()
        contentController.add(context.coordinator, name: "region")
        contentController.add(context.coordinator, name: "mapHeight")
        let configuration = WKWebViewConfiguration()
        configuration.userContentController = contentController
        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .clear
        webView.scrollView.backgroundColor = .clear
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.delaysContentTouches = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.setContentHuggingPriority(.fittingSizeLevel, for: .vertical)
        webView.setContentCompressionResistancePriority(.fittingSizeLevel, for: .vertical)
        context.coordinator.installShield(on: webView)
        context.coordinator.load(theme: theme, language: language, into: webView)
        return webView
    }

    func updateUIView(_ webView: WKWebView, context: Context) {
        context.coordinator.onSelect = onSelect
        context.coordinator.onHeight = onHeight
        context.coordinator.installShield(on: webView)
        if context.coordinator.theme != theme {
            context.coordinator.load(theme: theme, language: language, into: webView)
        } else if context.coordinator.language != language {
            context.coordinator.language = language
            context.coordinator.applyLanguage(in: webView)
        }
        context.coordinator.fitMap(in: webView)
    }

    final class Coordinator: NSObject, WKNavigationDelegate, WKScriptMessageHandler, UIGestureRecognizerDelegate {
        var onSelect: (String) -> Void
        var onHeight: (CGFloat) -> Void = { _ in }
        var theme: CharacterTheme?
        var language: AppLanguage = .ru
        private let mapPan = UIPanGestureRecognizer()

        init(onSelect: @escaping (String) -> Void) {
            self.onSelect = onSelect
            super.init()
            mapPan.cancelsTouchesInView = false
            mapPan.delaysTouchesBegan = false
            mapPan.delaysTouchesEnded = false
            mapPan.delegate = self
            mapPan.addTarget(self, action: #selector(keepMapPan))
        }

        @objc private func keepMapPan() {}

        func installShield(on webView: WKWebView) {
            if mapPan.view !== webView {
                webView.addGestureRecognizer(mapPan)
            }
            var current: UIView? = webView.superview
            while let view = current {
                if let scroll = view as? UIScrollView, scroll !== webView.scrollView {
                    scroll.panGestureRecognizer.require(toFail: mapPan)
                }
                current = view.superview
            }
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            true
        }

        func load(theme: CharacterTheme, language: AppLanguage, into webView: WKWebView) {
            self.theme = theme
            self.language = language
            guard let directory = Self.stage(theme: theme) else { return }
            let file = directory.appendingPathComponent("map.html")
            var components = URLComponents(url: file, resolvingAgainstBaseURL: false)
            components?.queryItems = [URLQueryItem(name: "v", value: String(Int(Date().timeIntervalSince1970)))]
            webView.loadFileURL(components?.url ?? file, allowingReadAccessTo: directory)
        }

        func applyLanguage(in webView: WKWebView) {
            let code = language.rawValue
            let themeCode = theme?.rawValue ?? "kz"
            let script = """
            (function(lang, theme) {
              var data = window.simplemaps_countrymap_mapdata;
              if (data && data.main_settings) {
                var ink = theme === 'kz' ? '#ffffff' : '#142033';
                data.main_settings.label_display = 'all';
                data.main_settings.hide_labels = 'no';
                data.main_settings.hide_eastern_labels = 'no';
                data.main_settings.label_size = '12';
                data.main_settings.label_color = ink;
                data.main_settings.label_hover_color = ink;
              }
              if (data && data.state_specific) {
                for (var id in data.state_specific) {
                  var state = data.state_specific[id];
                  state.url = '';
                  if (!state.original_name) state.original_name = state.name;
                  if (lang === 'kz' && state.name_kz) state.name = state.name_kz;
                  else if (lang === 'ru' && state.name_ru) state.name = state.name_ru;
                  else if (lang === 'en' && state.name_en) state.name = state.name_en;
                  else state.name = state.original_name;
                }
              }
              if (window.bindBatyrMap) window.bindBatyrMap();
            })('\(code)', '\(themeCode)');
            """
            webView.evaluateJavaScript(script)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            applyLanguage(in: webView)
            fitMap(in: webView)
        }

        func fitMap(in webView: WKWebView) {
            let script = """
            (function() {
              if (window.bindBatyrMap) window.bindBatyrMap();
              var root = document.getElementById('map');
              if (!root) return;
              var width = Math.round(root.clientWidth || root.getBoundingClientRect().width);
              if (width < 2) return;
              var map = window.simplemaps_countrymap;
              if (map && map.load && window.__batyrMapWidth !== width) {
                window.__batyrMapWidth = width;
                map.load();
              }
              if (window.styleBatyrMap) window.styleBatyrMap();
            })();
            """
            webView.evaluateJavaScript(script)
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if let url = navigationAction.request.url, url.scheme == "javascript" {
                if let regionID = Self.regionID(from: url) {
                    onSelect(regionID)
                }
                decisionHandler(.cancel)
                return
            }
            decisionHandler(.allow)
        }

        func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
            if message.name == "mapHeight" {
                let height = (message.body as? NSNumber)?.doubleValue ?? (message.body as? Double) ?? 0
                guard height > 40 else { return }
                DispatchQueue.main.async {
                    self.onHeight(CGFloat(height))
                }
                return
            }
            if let regionID = message.body as? String {
                onSelect(regionID)
            }
        }

        private static func stage(theme: CharacterTheme) -> URL? {
            let directory = FileManager.default.temporaryDirectory.appendingPathComponent("batyr-map-\(theme.rawValue)", isDirectory: true)
            do {
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                for name in [theme.mapDataFile, theme.mapEngineFile] {
                    guard let source = Bundle.main.url(forResource: name, withExtension: "js", subdirectory: "MapEngine")
                        ?? Bundle.main.url(forResource: name, withExtension: "js") else { return nil }
                    let destination = directory.appendingPathComponent("\(name).js")
                    if FileManager.default.fileExists(atPath: destination.path) {
                        try FileManager.default.removeItem(at: destination)
                    }
                    try FileManager.default.copyItem(at: source, to: destination)
                }
                let html = """
                <!DOCTYPE html>
                <html>
                <head>
                <meta charset="utf-8">
                <meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no">
                <style>
                  html, body { margin:0; padding:0; width:100%; height:auto; background:transparent; overflow:hidden; touch-action:none; }
                  #map { width:100%; background:transparent; touch-action:none; overflow:hidden; }
                  #map > div { width:100% !important; margin:0 !important; padding:0 !important; overflow:hidden !important; }
                </style>
                </head>
                <body>
                <div id="map"></div>
                <script>
                function handleMapClick(id) {
                  var now = Date.now();
                  if (window.__batyrLastRegion === id && now - (window.__batyrLastRegionAt || 0) < 400) return;
                  window.__batyrLastRegion = id;
                  window.__batyrLastRegionAt = now;
                  if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.region) {
                    window.webkit.messageHandlers.region.postMessage(String(id));
                  }
                }
                function styleBatyrMap() {
                  var root = document.getElementById('map');
                  if (!root) return 0;
                  var svg = root.querySelector('svg');
                  if (!svg) return 0;
                  var info = window.simplemaps_countrymap_mapinfo;
                  var view = info && info.initial_view;
                  var aspect = view ? (view.y2 - view.y) / (view.x2 - view.x) : 0;
                  if (!(aspect > 0.2 && aspect <= 1)) {
                    var box = svg.viewBox && svg.viewBox.baseVal;
                    aspect = box && box.width > 2 ? box.height / box.width : 0;
                  }
                  var width = root.clientWidth || window.innerWidth;
                  if (!(width > 2 && aspect > 0)) return 0;
                  var height = Math.round(width * aspect);
                  if (!(height > 40 && height <= width + 2)) return 0;
                  svg.setAttribute('width', String(width));
                  svg.setAttribute('height', String(height));
                  svg.setAttribute('preserveAspectRatio', 'xMidYMin meet');
                  svg.style.display = 'block';
                  svg.style.width = width + 'px';
                  svg.style.height = height + 'px';
                  svg.style.margin = '0';
                  svg.style.padding = '0';
                  svg.style.overflow = 'visible';
                  svg.style.pointerEvents = 'auto';
                  svg.style.touchAction = 'manipulation';
                  root.style.height = height + 'px';
                  root.style.pointerEvents = 'auto';
                  var holder = svg.parentNode;
                  if (holder && holder.style) {
                    holder.style.width = width + 'px';
                    holder.style.height = height + 'px';
                    holder.style.margin = '0';
                    holder.style.padding = '0';
                    holder.style.overflow = 'visible';
                    holder.style.pointerEvents = 'auto';
                    var siblings = holder.parentNode ? holder.parentNode.children : [];
                    for (var s = 0; s < siblings.length; s++) {
                      var sibling = siblings[s];
                      if (sibling !== holder && String(sibling.id || '').indexOf('zoom') < 0) sibling.style.pointerEvents = 'none';
                    }
                    var extras = holder.children;
                    for (var c = 0; c < extras.length; c++) {
                      if (extras[c] !== svg) extras[c].style.pointerEvents = 'none';
                    }
                  }
                  if (window.webkit && window.webkit.messageHandlers && window.webkit.messageHandlers.mapHeight) {
                    window.webkit.messageHandlers.mapHeight.postMessage(height);
                  }
                  return height;
                }
                function bindBatyrMap() {
                  var data = window.simplemaps_countrymap_mapdata;
                  if (data && data.main_settings) {
                    data.main_settings.all_states_zoomable = 'no';
                    data.main_settings.zoom = 'yes';
                    data.main_settings.manual_zoom = 'yes';
                    data.main_settings.zoom_mobile = 'yes';
                    data.main_settings.popups = 'off';
                  }
                  if (data && data.state_specific) {
                    for (var id in data.state_specific) {
                      if (data.state_specific[id]) data.state_specific[id].url = '';
                    }
                  }
                  var map = window.simplemaps_countrymap;
                  if (map && map.hooks) {
                    map.hooks.click_state = function(id) { window.handleMapClick(id); };
                    map.hooks.zoomable_click_state = function(id) { window.handleMapClick(id); };
                    map.hooks.complete = function() { window.styleBatyrMap(); };
                    map.hooks.refresh_complete = function() { window.styleBatyrMap(); };
                  }
                  styleBatyrMap();
                  if (!window.__batyrMapPointer) {
                    window.__batyrMapPointer = true;
                    function regionAt(x, y) {
                      var stack = document.elementsFromPoint ? document.elementsFromPoint(x, y) : [document.elementFromPoint(x, y)];
                      for (var i = 0; i < stack.length; i++) {
                        var node = stack[i];
                        while (node && node !== document) {
                          var cls = (node.getAttribute && node.getAttribute('class')) || '';
                          var match = cls.match(/sm_(?:state|label)_([A-Za-z0-9]+)/);
                          if (match) return match[1];
                          node = node.parentNode;
                        }
                      }
                      return '';
                    }
                    var touchStart = null;
                    document.addEventListener('touchstart', function(event) {
                      var point = event.changedTouches && event.changedTouches[0];
                      touchStart = point ? { x: point.clientX, y: point.clientY } : null;
                    }, true);
                    document.addEventListener('touchend', function(event) {
                      var point = event.changedTouches && event.changedTouches[0];
                      if (!point || !touchStart) return;
                      if (Math.abs(point.clientX - touchStart.x) > 10 || Math.abs(point.clientY - touchStart.y) > 10) return;
                      var id = regionAt(point.clientX, point.clientY);
                      if (id) window.handleMapClick(id);
                    }, true);
                    document.addEventListener('click', function(event) {
                      var id = regionAt(event.clientX, event.clientY);
                      if (id) window.handleMapClick(id);
                    }, true);
                  }
                }
                window.handleMapClick = handleMapClick;
                window.bindBatyrMap = bindBatyrMap;
                window.styleBatyrMap = styleBatyrMap;
                </script>
                <script src="\(theme.mapDataFile).js"></script>
                <script>bindBatyrMap();</script>
                <script src="\(theme.mapEngineFile).js"></script>
                <script>bindBatyrMap();</script>
                </body>
                </html>
                """
                try html.write(to: directory.appendingPathComponent("map.html"), atomically: true, encoding: .utf8)
                return directory
            } catch {
                return nil
            }
        }

        private static func regionID(from url: URL) -> String? {
            let raw = url.absoluteString.removingPercentEncoding ?? url.absoluteString
            guard let start = raw.range(of: "handleMapClick(") else { return nil }
            let rest = raw[start.upperBound...]
            let trimmed = rest.drop(while: { $0 == "'" || $0 == "\"" })
            let id = trimmed.prefix(while: { $0 != "'" && $0 != "\"" && $0 != ")" })
            return id.isEmpty ? nil : String(id)
        }
    }
}
