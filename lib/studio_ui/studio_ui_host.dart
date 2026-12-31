import 'dart:async';

import 'package:flutter/widgets.dart';

import 'studio_ui_config.dart';
import 'studio_brand_config.dart';
import 'studio_ui_transport_stub.dart'
    if (dart.library.io) 'studio_ui_transport_io.dart';

class StudioUiHost extends StatefulWidget {
  final String product;
  final Widget Function(BuildContext, StudioUiSettings) builder;
  /// Test injection only; production uses the fixed public read-only endpoint.
  final Future<String?> Function()? loader;
  final Future<String?> Function()? brandLoader;
  const StudioUiHost({
    super.key,
    required this.product,
    required this.builder,
    this.loader,
    this.brandLoader,
  });

  static StudioUiSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StudioUiScope>()?.settings ??
      const StudioUiSettings.defaults();

  static StudioBrandSettings brandOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StudioUiScope>()?.brand ??
      const StudioBrandSettings.defaults();

  @override
  State<StudioUiHost> createState() => _StudioUiHostState();
}

class _StudioUiHostState extends State<StudioUiHost>
    with WidgetsBindingObserver {
  StudioUiSettings _settings = const StudioUiSettings.defaults();
  StudioBrandSettings _brand = const StudioBrandSettings.defaults();
  Timer? _timer;
  bool _fetching = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _start();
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
      await Future.wait([_refreshUi(), if (widget.product == 'atom') _refreshBrand()]);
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
    child: Builder(builder: (context) => widget.builder(context, _settings)),
  );
}

class _StudioUiScope extends InheritedWidget {
  final StudioUiSettings settings;
  final StudioBrandSettings brand;
  const _StudioUiScope({required this.settings, required this.brand, required super.child});
  @override
  bool updateShouldNotify(_StudioUiScope oldWidget) =>
      oldWidget.settings != settings || oldWidget.brand != brand;
}
