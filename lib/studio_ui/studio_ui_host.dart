import 'dart:async';

import 'package:flutter/widgets.dart';

import 'studio_ui_config.dart';
import 'studio_brand_config.dart';
import 'studio_design_config.dart';
import 'studio_native_config.dart';
import 'studio_native_cache.dart';
import 'studio_ui_transport_stub.dart'
    if (dart.library.io) 'studio_ui_transport_io.dart';

class StudioUiHost extends StatefulWidget {
  final String product;
  final Widget Function(BuildContext, StudioUiSettings) builder;
  /// Test injection only; production uses the fixed public read-only endpoint.
  final Future<String?> Function()? loader;
  final Future<String?> Function()? brandLoader;
  final Future<String?> Function()? designLoader;
  final Future<String?> Function()? nativeLoader;
  const StudioUiHost({
    super.key,
    required this.product,
    required this.builder,
    this.loader,
    this.brandLoader,
    this.designLoader,
    this.nativeLoader,
  });

  static StudioUiSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StudioUiScope>()?.settings ??
      const StudioUiSettings.defaults();

  static StudioBrandSettings brandOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StudioUiScope>()?.brand ??
      const StudioBrandSettings.defaults();

  static StudioDesignSettings designOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StudioUiScope>()?.design ??
      const StudioDesignSettings.defaults();

  static StudioNativeSettings nativeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StudioUiScope>()?.native ??
      const StudioNativeSettings.defaults();

  @override
  State<StudioUiHost> createState() => _StudioUiHostState();
}

class _StudioUiHostState extends State<StudioUiHost>
    with WidgetsBindingObserver {
  StudioUiSettings _settings = const StudioUiSettings.defaults();
  StudioBrandSettings _brand = const StudioBrandSettings.defaults();
  StudioDesignSettings _design = const StudioDesignSettings.defaults();
  StudioNativeSettings _native = const StudioNativeSettings.defaults();
  Timer? _timer;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if(_useNativeCache)unawaited(_restoreNativeCache());
    _start();
  }

  bool get _useNativeCache=>widget.product=='atom'&&widget.nativeLoader==null&&
    const bool.fromEnvironment('ANITHIX_NATIVE_UI_ENABLED');
  Future<void> _restoreNativeCache() async {
    final last=await StudioNativeCache.load();
    if(mounted&&last!=null&&last.revision>_native.revision)setState(()=>_native=last);
  }

  void _start() {
    if (_timer != null) return;
    unawaited(_refresh());
    _timer = Timer.periodic(const Duration(minutes: 1), (_) {
      unawaited(_refresh());
    });
  }

  Future<void> _refresh() async {
    if (_fetching) return;
    _fetching = true;
    try {
      await Future.wait([_refreshUi(), if (widget.product == 'atom') ...[_refreshBrand(),_refreshDesign(),_refreshNative()]]);
    } finally {
      _fetching = false;
    }
  }

  Future<void> _refreshUi() async {
    try {
      final raw = await (widget.loader ?? fetchPublishedStudioUi)();
      if (raw == null || !mounted) return;
      final next = StudioUiSettings.parse(raw, widget.product);
      if (next.revision <= _settings.revision) return; // reject rollback/replay
      setState(() => _settings = next);
    } catch (_) {
      // Retain the last validated settings in memory; defaults on cold start.
    }
  }

  Future<void> _refreshBrand() async {
    try {
      final raw = await (widget.brandLoader ?? fetchPublishedStudioBrand)();
      if (raw == null || !mounted) return;
      final next = StudioBrandSettings.parse(raw);
      if (next.revision <= _brand.revision) return;
      setState(() => _brand = next);
    } catch (_) {
      // Last good identity stays applied independently of component settings.
    }
  }

  Future<void> _refreshDesign() async {
    try {
      final raw = await (widget.designLoader ?? fetchPublishedStudioDesign)();
      if(raw==null||!mounted)return;
      final next=StudioDesignSettings.parse(raw);
      if(next.revision<=_design.revision)return;
      setState(()=>_design=next);
    }catch(_){ /* retain last valid independent design revision */ }
  }

  Future<void> _refreshNative() async {
    try {
      final raw=await (widget.nativeLoader??fetchPublishedStudioNative)();
      if(raw==null||!mounted)return;
      final next=StudioNativeSettings.parse(raw);
      if(next.revision<=_native.revision)return;
      setState(()=>_native=next);
      if(_useNativeCache)await StudioNativeCache.save(raw);
    } catch (_) { /* retain last validated native revision */ }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _start();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _StudioUiScope(
    settings: _settings,
    brand: _brand,
    design: _design,
    native: _native,
    child: Builder(builder: (context) => widget.builder(context, _settings)),
  );
}

class _StudioUiScope extends InheritedWidget {
  final StudioUiSettings settings;
  final StudioBrandSettings brand;
  final StudioDesignSettings design;
  final StudioNativeSettings native;
  const _StudioUiScope({required this.settings, required this.brand, required this.design, required this.native, required super.child});
  @override
  bool updateShouldNotify(_StudioUiScope oldWidget) =>
      oldWidget.settings != settings || oldWidget.brand != brand || oldWidget.design != design || oldWidget.native != native;
}
