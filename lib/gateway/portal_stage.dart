import 'dart:async';
import 'dart:io';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../portal/net_sensor.dart';
import '../portal/push_bridge.dart';
import '../portal/transport.dart';
import '../portal/vault.dart';
import 'offline_screen.dart';

/// Optional pre-warm hook called by the boot gateway right before
/// it constructs the stage. Cheap on Android — kept for parity with
/// projects that pre-init the WebView engine here.
Future<void> warmPortalEngine() async {}

/// Full-screen WebView shell that hosts the gray-side content URL.
///
/// Notable details (lifted from the pitfalls checklist, do not
/// remove without re-checking the corresponding pitfall):
///   • Connectivity stream is *debounced* by 800ms before routing
///     to the offline screen — VPN handoffs flap for a few hundred
///     ms and would otherwise cause a flash to the no-internet UI.
///   • `onWebResourceError` immediately raises the loading shroud
///     so the native Android error page (the chrome-dino-style
///     "Webpage not available" view) is never visible.
///   • `scrollIntoView` uses `behavior:'auto'` — never `smooth` —
///     because smooth scroll fights the keyboard animation on
///     several OEM WebViews.
///   • `_softenSafeAreaCss` guard `kbOpen()` prevents re-applying
///     viewport-fit while the soft keyboard is animating.
class PortalStage extends StatefulWidget {
  final String initialUrl;
  final Vault vault;
  final PushBridge push;
  final NetSensor sensor;

  const PortalStage({
    super.key,
    required this.initialUrl,
    required this.vault,
    required this.push,
    required this.sensor,
  });

  @override
  State<PortalStage> createState() => _PortalStageState();
}

class _PortalStageState extends State<PortalStage>
    with WidgetsBindingObserver {
  late final WebViewController _controller;
  bool _spinning = true;
  bool _routedToOffline = false;
  String? _lastMainFrameUrl;
  int _redirectRetries = 0;

  StreamSubscription<List<ConnectivityResult>>? _connSub;
  Timer? _connDebounce;

  static const _redirectRetryLimit = 3;
  static const _offlineDebounce = Duration(milliseconds: 800);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _applyImmersive();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent(transport.userAgent)
      ..setBackgroundColor(Colors.black)
      ..enableZoom(false)
      ..setNavigationDelegate(_buildDelegate());

    _setupAndroidPlatform();
    _controller.loadRequest(Uri.parse(widget.initialUrl));

    widget.push.onPushTarget = (url) {
      if (mounted) _controller.loadRequest(Uri.parse(url));
    };

    _connSub = widget.sensor.statusStream.listen(_onConnectivity);
  }

  NavigationDelegate _buildDelegate() {
    return NavigationDelegate(
      onPageStarted: (_) {
        if (mounted) setState(() => _spinning = true);
      },
      onPageFinished: (_) {
        if (mounted) setState(() => _spinning = false);
        _redirectRetries = 0;
        _softenSafeAreaCss();
        _hoistFocusedInput();
      },
      onWebResourceError: _handleWebError,
      onHttpError: (_) {},
      onNavigationRequest: (request) {
        final uri = Uri.tryParse(request.url);
        if (uri == null) return NavigationDecision.prevent;

        const inlineSchemes = {'http', 'https', 'about', 'data', 'blob'};
        if (inlineSchemes.contains(uri.scheme)) {
          if (request.isMainFrame) _lastMainFrameUrl = request.url;
          return NavigationDecision.navigate;
        }

        _launchExternal(uri);
        return NavigationDecision.prevent;
      },
    );
  }

  void _handleWebError(WebResourceError err) {
    if (err.isForMainFrame != true) return;
    final blurb = err.description.toLowerCase();

    final isRedirectLoop = blurb.contains('too_many_redirects') ||
        blurb.contains('too many redirects') ||
        err.errorCode == -1007 ||
        err.errorCode == -9;

    if (isRedirectLoop &&
        _lastMainFrameUrl != null &&
        _redirectRetries < _redirectRetryLimit) {
      _redirectRetries++;
      _controller.loadRequest(Uri.parse(_lastMainFrameUrl!));
      return;
    }

    // Cover the WebView with the spinner overlay *immediately* so
    // the Android system error page is never visible to the user.
    if (mounted) setState(() => _spinning = true);

    final isNetDrop = blurb.contains('name_not_resolved') ||
        blurb.contains('err_name_not_resolved') ||
        blurb.contains('internet_disconnected') ||
        blurb.contains('network_changed') ||
        err.errorCode == -105 ||
        err.errorCode == -106 ||
        err.errorCode == -21;

    if (isNetDrop) {
      _routeToOffline();
    } else {
      _routeToOfflineIfReallyDown();
    }
  }

  void _setupAndroidPlatform() {
    if (!Platform.isAndroid) return;
    final platform = _controller.platform;
    if (platform is! AndroidWebViewController) return;

    platform.setMediaPlaybackRequiresUserGesture(false);
    platform.setOnShowFileSelector(_handleFileSelector);

    final cookies = AndroidWebViewCookieManager(
      AndroidWebViewCookieManagerCreationParams
          .fromPlatformWebViewCookieManagerCreationParams(
        const PlatformWebViewCookieManagerCreationParams(),
      ),
    );
    cookies.setAcceptThirdPartyCookies(platform, true);
  }

  Future<List<String>> _handleFileSelector(FileSelectorParams params) async {
    try {
      // file_picker is pinned to 8.1.4 — call the instance API; the
      // static `FilePicker.pickFiles` is deprecated and disappears
      // in 10.x.
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: params.mode == FileSelectorMode.openMultiple,
        type: FileType.any,
      );
      if (result == null) return const [];
      return result.files
          .where((f) => f.path != null)
          .map((f) => Uri.file(f.path!).toString())
          .toList();
    } catch (_) {
      return const [];
    }
  }

  void _onConnectivity(List<ConnectivityResult> results) {
    final allNone = results.every((r) => r == ConnectivityResult.none);
    if (!allNone) {
      _connDebounce?.cancel();
      return;
    }
    _connDebounce?.cancel();
    _connDebounce = Timer(_offlineDebounce, _routeToOffline);
  }

  Future<void> _routeToOfflineIfReallyDown() async {
    if (_routedToOffline) return;
    final online = await widget.sensor.isOnline();
    if (!online) _routeToOffline();
  }

  void _routeToOffline() {
    if (_routedToOffline || !mounted) return;
    _routedToOffline = true;
    () async {
      final currentUrl = await _controller.currentUrl() ?? widget.initialUrl;
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OfflineScreen(
            retryTarget: (_) => PortalStage(
              initialUrl: currentUrl,
              vault: widget.vault,
              push: widget.push,
              sensor: widget.sensor,
            ),
          ),
        ),
      );
    }();
  }

  void _applyImmersive() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _applyImmersive();
  }

  Future<void> _launchExternal(Uri uri) async {
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {}
  }

  Future<bool> _backIntoHistory() async {
    if (await _controller.canGoBack()) {
      await _controller.goBack();
    }
    return false;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connSub?.cancel();
    _connDebounce?.cancel();
    widget.push.onPushTarget = null;
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final isLandscape = media.orientation == Orientation.landscape;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop) await _backIntoHistory();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        // adjustResize is set in AndroidManifest — Flutter must NOT
        // also resize, otherwise the WebView receives two layout
        // requests and the keyboard visibly jumps.
        resizeToAvoidBottomInset: false,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Padding(
              padding: isLandscape
                  ? EdgeInsets.only(
                      left: media.viewPadding.left,
                      right: media.viewPadding.right,
                    )
                  : EdgeInsets.only(top: media.viewPadding.top),
              child: WebViewWidget(controller: _controller),
            ),
            if (_spinning)
              Container(
                color: Colors.black.withValues(alpha: 0.55),
                child: const Center(
                  child: CircularProgressIndicator(
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Color(0xFFFF7733)),
                    strokeWidth: 2.6,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── JS injections ───────────────────────────────────────

  void _hoistFocusedInput() {
    _controller.runJavaScript(r'''
(function() {
  if (window.__bfHoisted) return;
  window.__bfHoisted = true;

  function isTextish(el) {
    if (!el) return false;
    var tag = el.tagName;
    return tag === 'INPUT' || tag === 'TEXTAREA' || el.isContentEditable;
  }

  function nudge() {
    var el = document.activeElement;
    if (!isTextish(el)) return;
    var vp = window.visualViewport;
    if (vp) {
      var rect = el.getBoundingClientRect();
      var floor = vp.offsetTop + vp.height;
      if (rect.bottom > floor - 18 || rect.top < vp.offsetTop) {
        // behavior:'auto' — smooth scroll conflicts with the
        // keyboard animation and produces jitter.
        el.scrollIntoView({ behavior: 'auto', block: 'nearest' });
      }
    } else {
      el.scrollIntoView({ behavior: 'auto', block: 'nearest' });
    }
  }

  document.addEventListener('focusin', function(e) {
    if (isTextish(e.target)) {
      // Single delayed nudge — multiple timers at 250/500/800ms
      // make the keyboard pulse twice.
      setTimeout(nudge, 360);
    }
  });

  if (window.visualViewport) {
    var lastH = window.visualViewport.height;
    window.visualViewport.addEventListener('resize', function() {
      var h = window.visualViewport.height;
      if (h < lastH) setTimeout(nudge, 140);
      lastH = h;
    });
  }
})();
''');
  }

  void _softenSafeAreaCss() {
    _controller.runJavaScript(r'''
(function() {
  if (window.__bfSafeAreaRunning) return;
  window.__bfSafeAreaRunning = true;

  var STYLE_ID = '__bfSafeAreaTrim';
  var CSS_TEXT =
    ':root{' +
      '--safe-area-inset-top:0px!important;' +
      '--safe-area-inset-right:0px!important;' +
      '--safe-area-inset-bottom:0px!important;' +
      '--safe-area-inset-left:0px!important;' +
      '--sat:0px!important;--sar:0px!important;' +
      '--sab:0px!important;--sal:0px!important;' +
      '--safe-top:0px!important;--safe-right:0px!important;' +
      '--safe-bottom:0px!important;--safe-left:0px!important;' +
    '}' +
    'html,body,#__nuxt,#__layout,#app,#root,' +
    '.gameview-mobile-header{' +
      'padding-top:0!important;' +
      'padding-left:0!important;' +
      'padding-right:0!important;' +
      'margin-top:0!important;' +
    '}';

  function keyboardOpen() {
    if (!window.visualViewport) return false;
    return window.visualViewport.height < window.innerHeight * 0.75;
  }

  function apply() {
    // Skip while the soft keyboard is animating — patching the
    // viewport meta forces a WKWebView layout recalc that the
    // keyboard animation cannot recover from.
    if (keyboardOpen()) return;
    var head = document.head || document.documentElement;
    if (!head) return;
    var meta = document.querySelector('meta[name="viewport"]');
    if (meta && !/viewport-fit\s*=\s*contain/i.test(meta.getAttribute('content') || '')) {
      var stripped = (meta.getAttribute('content') || '')
        .replace(/,?\s*viewport-fit\s*=\s*\w+/ig, '')
        .trim();
      meta.setAttribute(
        'content',
        stripped + (stripped ? ', ' : '') + 'viewport-fit=contain',
      );
    }
    var sheet = document.getElementById(STYLE_ID);
    if (!sheet) {
      sheet = document.createElement('style');
      sheet.id = STYLE_ID;
      head.appendChild(sheet);
    }
    if (sheet.textContent !== CSS_TEXT) sheet.textContent = CSS_TEXT;
    if (head.lastElementChild !== sheet) head.appendChild(sheet);
  }

  apply();

  ['pushState', 'replaceState'].forEach(function(fn) {
    var original = history[fn];
    history[fn] = function() {
      var ret = original.apply(this, arguments);
      setTimeout(apply, 80);
      setTimeout(apply, 420);
      return ret;
    };
  });
  window.addEventListener('popstate', function() { setTimeout(apply, 80); });
  setInterval(apply, 2700);
})();
''');
  }
}
