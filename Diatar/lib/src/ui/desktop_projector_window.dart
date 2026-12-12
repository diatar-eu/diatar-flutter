import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:ui' as ui;

import 'package:desktop_multi_window/desktop_multi_window.dart';
import 'package:diatar_common/diatar_common.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

import 'desktop_projector_input_layer.dart';

class DesktopProjectorWindow extends StatefulWidget {
  const DesktopProjectorWindow({super.key, required this.monitor});

  /// A kiválasztott monitor indexe. -1 esetén az utolsó (jobb szélső) kijelző.
  final int monitor;

  @override
  State<DesktopProjectorWindow> createState() => _DesktopProjectorWindowState();
}

class _DesktopProjectorWindowState extends State<DesktopProjectorWindow>
    with WindowListener {
  static const String _channelName = 'diatar/desktop_projector';
  static const String _controlChannelName = 'diatar/desktop_projector_control';
  static const MethodChannel _windowsWirelessProjector = MethodChannel(
    'diatar/windows_wireless_projector',
  );

  final WindowMethodChannel _channel = const WindowMethodChannel(
    _channelName,
    mode: ChannelMode.unidirectional,
  );

  /// A vezérlő (fő) ablak felé menő csatorna: egyirányú, mert a
  /// kezelőt a főablak regisztrálja, a vetítőablak csak hív rajta.
  final WindowMethodChannel _controlChannel = const WindowMethodChannel(
    _controlChannelName,
    mode: ChannelMode.unidirectional,
  );
  final DesktopProjectorController _controller = DesktopProjectorController();
  int _mainMonitor = -1;
  bool _windowReady = false;
  String? _wirelessDisplayName;
  String? _linuxShareTitle;
  bool _shareWindowReady = false;
  bool _placementSuspended = false;
  Future<void>? _placementTransition;
  int _placementGeneration = 0;

  @override
  void initState() {
    super.initState();
    // The projector runs in a separate Flutter engine, so its notation
    // images must be loaded independently from the main window.
    // Booting the JavaScript engine is the expensive part of an Aretino
    // slide, not rendering one, so it happens here rather than on the first
    // chant (plans/aretino-projection-v1.md, Decision 6).
    unawaited(AretinoRenderService.instance.ensureLoaded());

    unawaited(
      KottaAssets.ensureLoaded().then((_) {
        if (mounted) {
          setState(() {});
        }
      }),
    );
    unawaited(_bootstrap());
  }

  bool _shuttingDown = false;

  /// Leállítja a vetítőablakot: előbb leiratkozik a natív ablakcsatornákról
  /// (hogy a következő megnyitáskor ne kapjunk CHANNEL_LIMIT_REACHED hibát,
  /// mivel a csatorna regisztrációja a natív oldalon az izolátum leállása
  /// után is megmarad), majd bezárja az ablakot.
  Future<void> _shutdown() async {
    if (_shuttingDown) {
      return;
    }
    _shuttingDown = true;
    await _channel.setMethodCallHandler(null);
    await _controlChannel.setMethodCallHandler(null);
    await windowManager.setPreventClose(false);
    await windowManager.close();
  }

  Future<void> _bootstrap() async {
    final WindowController windowController =
        await WindowController.fromCurrentEngine();
    final Map<String, dynamic> args = _decodeArguments(
      windowController.arguments,
    );
    final int requestedMonitor = (args['monitor'] as int?) ?? widget.monitor;
    _mainMonitor = (args['mainMonitor'] as int?) ?? -1;
    _wirelessDisplayName = args['wirelessDisplayName'] as String?;
    _linuxShareTitle = args['linuxShareTitle'] as String?;
    _controller.applyMonitor(requestedMonitor);
    // Nincs per-window bezáró csatorna: a bridge egységesen elrejti a
    // vetítőablakot (lásd: DesktopProjectorBridge._closeWindow), így a
    // korábbi `window_close` bezáró útnak nincs küldője. Az egyetlen
    // levezetési pont a `CHANNEL_LIMIT_REACHED` kezelése lent.
    try {
      await _channel.setMethodCallHandler(_handleProjectorMethodCall);
    } catch (error) {
      if (_isChannelLimitReached(error)) {
        await _shutdown();
        return;
      }
      rethrow;
    }
    await windowManager.ensureInitialized();
    windowManager.addListener(this);
    // macOS-en a `setSkipTaskbar(true)` az NSApplication activation policy-ját
    // `.accessory`-ra állítja, ami az EGÉSZ alkalmazást eltünteti a Dock-ból.
    // Mivel a vetítőablak amúgy sem jelenik meg külön a Dock-ban (egy app = egy
    // dock ikon), macOS-en nem használjuk a skipTaskbar-t.
    final bool useSkipTaskbar = !Platform.isMacOS;
    await windowManager.waitUntilReadyToShow(
      WindowOptions(
        titleBarStyle: TitleBarStyle.hidden,
        backgroundColor: Colors.black,
        alwaysOnTop: true,
        skipTaskbar: useSkipTaskbar,
        windowButtonVisibility: false,
      ),
    );
    await windowManager.setAsFrameless();
    if (useSkipTaskbar) {
      await windowManager.setSkipTaskbar(true);
    }
    await windowManager.setPreventClose(true);
    _windowReady = true;
    await _applyWindowPlacement(_controller.monitor);
    // A vezérlőcsatorna egyirányú: azt a főablak regisztrálja, a vetítőablak
    // csak hív rajta. Jelezzük a vezérlőnek, hogy az adatcsatorna készen áll,
    // és elküldheti a függőben lévő állapotot.
    await _notifyControlReady();
  }

  /// Jelzi a vezérlőablaknak, hogy a vetítő motor készen áll. A csatorna
  /// regisztrációja a főablaknál az induláskor megtörténik, de az első
  /// pillanatokban még hiányozhat; ezért rövid ideig újrapróbáljuk.
  Future<void> _notifyControlReady() async {
    for (int attempt = 0; attempt < 10; attempt++) {
      try {
        await _controlChannel.invokeMethod<void>('ready');
        return;
      } catch (_) {
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }
  }

  Future<dynamic> _handleProjectorMethodCall(MethodCall call) async {
    if (call.method == 'share_size') {
      final ui.Size size = await windowManager.getSize();
      return <double>[size.width, size.height];
    }

    if (call.method == 'suspend_placement') {
      _placementSuspended = true;
      _placementGeneration++;
      _shareWindowReady = false;
      await windowManager.hide();
      return null;
    }

    if (call.method == 'relocate') {
      _placementSuspended = false;
      final Map<String, dynamic> payload = Map<String, dynamic>.from(
        call.arguments as Map,
      );
      final int? monitor = payload['monitor'] as int?;
      final int? mainMonitor = payload['mainMonitor'] as int?;
      if (payload.containsKey('wirelessDisplayName')) {
        _wirelessDisplayName = payload['wirelessDisplayName'] as String?;
      }
      final String? shareTitle = payload['linuxShareTitle'] as String?;
      final bool wasSharing = _linuxShareTitle != null;
      if (_linuxShareTitle != shareTitle) {
        _linuxShareTitle = shareTitle;
        _shareWindowReady = false;
      }
      if (mainMonitor != null) {
        _mainMonitor = mainMonitor;
      }
      if (monitor != null) {
        _controller.applyMonitor(monitor);
      }
      if (_linuxShareTitle != null && !_windowReady) {
        return false;
      }
      if (wasSharing && _linuxShareTitle == null) {
        await windowManager.setSkipTaskbar(true);
      }
      await _applyWindowPlacement(_controller.monitor);
      return _shareWindowReady;
    }

    if (call.method == 'dialog_mode') {
      // A macOS fájlpárbeszédablakok a `runModal` alapú natív útvonalon
      // mennek (lásd: `macos_file_panels`), így erre az üzenetre nincs
      // szükség. A beérkező üzeneteket figyelmen kívül hagyjuk.
      return null;
    }

    if (call.method == 'focus') {
      // A vezérlőablak elrejtése után a vetítő veszi át a fókuszt, hogy a
      // gyorsbillentyűket megkapja.
      try {
        await windowManager.focus();
      } catch (_) {
        // nem kritikus
      }
      return null;
    }

    final int previousMonitor = _controller.monitor;
    final dynamic result = await _controller.handleMethodCall(call);
    if (call.method == 'settings' &&
        _wirelessDisplayName == null &&
        _linuxShareTitle == null &&
        previousMonitor != _controller.monitor) {
      await _applyWindowPlacement(_controller.monitor);
    }
    return result;
  }

  Future<void> _applyWindowPlacement(int requestedMonitor) {
    if (!_windowReady || _placementSuspended) {
      return Future<void>.value();
    }
    final int generation = ++_placementGeneration;
    final Future<void> pending = _placementTransition ?? Future<void>.value();
    late final Future<void> transition;
    transition = pending
        .then((_) => _placeWindow(requestedMonitor, generation))
        .whenComplete(() {
          if (identical(_placementTransition, transition)) {
            _placementTransition = null;
          }
        });
    _placementTransition = transition;
    return transition;
  }

  Future<void> _placeWindow(int requestedMonitor, int generation) async {
    if (!_isCurrentPlacement(generation)) {
      return;
    }
    try {
      final String? wirelessDisplayName = _wirelessDisplayName;
      if (Platform.isWindows && wirelessDisplayName != null) {
        for (int attempt = 0; attempt < 3; attempt++) {
          final bool? placed = await _windowsWirelessProjector
              .invokeMethod<bool>('place', wirelessDisplayName);
          if (placed == true || !_isCurrentPlacement(generation)) {
            return;
          }
          if (attempt < 2) {
            await Future<void>.delayed(const Duration(milliseconds: 100));
            if (!_isCurrentPlacement(generation)) {
              return;
            }
          }
        }
        return;
      }

      final String? shareTitle = _linuxShareTitle;
      if (shareTitle != null) {
        if (!_shareWindowReady) {
          await _showShareWindow(shareTitle, generation);
        }
        return;
      }
      final List<Display> displays = await screenRetriever.getAllDisplays();
      if (generation != _placementGeneration) {
        return;
      }
      if (displays.isEmpty) {
        await windowManager.hide();
        return;
      }
      final List<Display> sorted = List<Display>.of(displays)
        ..sort(
          (Display a, Display b) => (a.visiblePosition?.dx ?? 0).compareTo(
            b.visiblePosition?.dx ?? 0,
          ),
        );
      final int targetIndex =
          requestedMonitor >= 0 && requestedMonitor < sorted.length
          ? requestedMonitor
          : sorted.length - 1;
      final Display target = sorted[targetIndex];
      final ui.Offset position = target.visiblePosition ?? ui.Offset.zero;
      final ui.Rect displayRect = position & target.size;
      await windowManager.setBounds(displayRect);
      final bool sameMonitor = _mainMonitor >= 0 && _mainMonitor == targetIndex;
      // Ha a vetítő ablak a vezérlő ablakkal azonos monitoron van, akkor
      // ne legyen mindig felül, hogy a vezérlő ablak kerülhessen a tetejére.
      await windowManager.setAlwaysOnTop(!sameMonitor);
      // A kijelző teljes fizikai területére helyezzük az ablakot. A
      // visibleSize csak a munkaterületet adja vissza, ezért a tálca vagy
      // panel mellett fekete sávot hagyna.
      await windowManager.setFullScreen(false);
      await windowManager.setBounds(displayRect, animate: false);
      final bool useNativeFullscreen = Platform.isWindows || Platform.isLinux;
      if (useNativeFullscreen) {
        await windowManager.setFullScreen(true);
      }
      if (generation != _placementGeneration) {
        return;
      }
      await windowManager.show(inactive: true);
      // Biztonsági újraalkalmazás: futás közbeni monitorváltáskor a
      // window_manager néha nem érvényesíti azonnal az alwaysOnTop
      // beállítást.
      await Future<void>.delayed(const Duration(milliseconds: 120));
      if (generation != _placementGeneration) {
        return;
      }
      await windowManager.setAlwaysOnTop(!sameMonitor);
      await _requestControlForeground();
    } catch (_) {
      // Nem kritikus: következő settings/relocate ciklus újrapróbálja.
    }
  }

  bool _isCurrentPlacement(int generation) =>
      mounted && !_shuttingDown && generation == _placementGeneration;

  Future<void> _showShareWindow(String title, int generation) async {
    final Display primary = await screenRetriever.getPrimaryDisplay();
    final ui.Size available = primary.visibleSize ?? primary.size;
    final double width = (available.width * 0.7)
        .clamp(1.0, available.height * 0.7 * 16 / 9)
        .toDouble();
    await windowManager.setFullScreen(false);
    await windowManager.setSize(ui.Size(width, width * 9 / 16));
    await windowManager.setAlwaysOnTop(false);
    await windowManager.setSkipTaskbar(false);
    await windowManager.setTitle(title);
    if (generation == _placementGeneration) {
      await windowManager.show(inactive: true);
      _shareWindowReady = generation == _placementGeneration;
    }
  }

  Future<void> _requestControlForeground() async {
    try {
      await _controlChannel.invokeMethod('focusControl');
    } catch (_) {
      // nem kritikus
    }
  }

  Map<String, dynamic> _decodeArguments(String raw) {
    if (raw.trim().isEmpty) {
      return <String, dynamic>{};
    }
    final Object decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return decoded.cast<String, dynamic>();
    }
    return <String, dynamic>{};
  }

  bool _isChannelLimitReached(Object error) {
    return error.toString().contains('CHANNEL_LIMIT_REACHED');
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    unawaited(_channel.setMethodCallHandler(null));
    unawaited(_controlChannel.setMethodCallHandler(null));
    _controller.dispose();
    super.dispose();
  }

  /// A felhasználó bezárta a vetítőablakot.
  ///
  /// A bridge az ablakot sosem zárja be, csak elrejti, így itt is az
  /// elrejtés a helyes válasz: az ablak és a natív csatorna-regisztráció
  /// életben marad, és a következő engedélyezéskor azonnal újra használható
  /// (a bezárás a Linuxon a regisztráció elvesztéséhez vezetne).
  @override
  void onWindowClose() {
    if (_shuttingDown) {
      return;
    }
    _shareWindowReady = false;
    unawaited(windowManager.hide());
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: DesktopProjectorInputLayer(
            child: Scaffold(
              backgroundColor: Colors.black,
              body: MouseRegion(
                cursor: SystemMouseCursors.none,
                child: CustomPaint(
                  painter: ProjectorPainter(
                    frame: _controller.activeFrame,
                    globals: _controller.globals,
                    settings: _controller.settings,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class DesktopProjectorController extends ChangeNotifier {
  ProjectionGlobals globals = const ProjectionGlobals().copyWith(
    projecting: true,
  );
  AppSettings settings = const AppSettings();
  ProjectionFrame? diaFrame = const LogoFrame(0);
  ProjectionFrame? blankFrame;
  int monitor = -1;
  Timer? _logoTimer;
  bool _disposed = false;

  Future<dynamic> handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'settings':
        _applySettings(
          AppSettings.fromMap(Map<String, dynamic>.from(call.arguments as Map)),
        );
        return null;
      case 'state':
        _onState(
          Uint8List.fromList(List<int>.from(call.arguments as List<int>)),
        );
        return null;
      case 'text':
        _onText(
          Uint8List.fromList(List<int>.from(call.arguments as List<int>)),
        );
        return null;
      case 'rendered_text':
        return _onRenderedText(
          Uint8List.fromList(List<int>.from(call.arguments as List<int>)),
        );
      case 'pic':
        await _onPic(
          Uint8List.fromList(List<int>.from(call.arguments as List<int>)),
        );
        return null;
      case 'blank':
        await _onBlank(
          Uint8List.fromList(List<int>.from(call.arguments as List<int>)),
        );
        return null;
      case 'idle':
        return null;
      default:
        throw MissingPluginException(
          'Unknown projector method: ${call.method}',
        );
    }
  }

  void applyMonitor(int value) {
    monitor = value;
  }

  void _applySettings(AppSettings newSettings) {
    if (_disposed) {
      return;
    }
    settings = newSettings;
    monitor = newSettings.desktopProjectorMonitor;
    notifyListeners();
  }

  void _onState(Uint8List bytes) {
    if (_disposed) {
      return;
    }
    final RecStateRecord record = RecStateRecord.fromBytes(bytes);
    globals = globals.fromState(record);
    notifyListeners();
  }

  void _onText(Uint8List bytes) {
    if (_disposed) {
      return;
    }
    diaFrame = TextFrame(record: RecTextRecord.fromBytes(bytes));
    notifyListeners();
  }

  Future<bool> _onRenderedText(Uint8List bytes) async {
    if (_disposed) {
      return false;
    }
    final RecImageRecord record = RecImageRecord.fromBytes(bytes);
    final ui.Image? image = await _decodeImage(record.imageBytes);
    if (image == null) {
      return false;
    }
    diaFrame = ImageFrame(image: image, bgMode: 2);
    notifyListeners();
    return true;
  }

  Future<void> _onPic(Uint8List bytes) async {
    if (_disposed) {
      return;
    }
    final RecImageRecord record = RecImageRecord.fromBytes(bytes);
    final ui.Image? image = await _decodeImage(record.imageBytes);
    if (image == null) {
      return;
    }
    diaFrame = ImageFrame(image: image, bgMode: 1);
    notifyListeners();
  }

  Future<void> _onBlank(Uint8List bytes) async {
    if (_disposed) {
      return;
    }
    final RecImageRecord record = RecImageRecord.fromBytes(bytes);
    final ui.Image? image = await _decodeImage(record.imageBytes);
    if (image == null) {
      return;
    }
    blankFrame = ImageFrame(image: image, bgMode: globals.bgMode);
    notifyListeners();
  }

  ProjectionFrame? get activeFrame {
    if (globals.projecting) {
      return diaFrame;
    }
    if (globals.isBlankPic && globals.showBlankPic && blankFrame != null) {
      return blankFrame;
    }
    return null;
  }

  Future<ui.Image?> _decodeImage(Uint8List bytes) async {
    if (bytes.isEmpty) {
      return null;
    }
    try {
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo frame = await codec.getNextFrame();
      return frame.image;
    } catch (_) {
      return null;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _logoTimer?.cancel();
    super.dispose();
  }
}
