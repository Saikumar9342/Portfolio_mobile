import 'dart:async';

import 'package:flutter/widgets.dart';

import 'studio_ui_config.dart';
import 'studio_ui_transport_stub.dart'
    if (dart.library.io) 'studio_ui_transport_io.dart';

class StudioUiHost extends StatefulWidget {
  final String product;
  final Widget Function(BuildContext, StudioUiSettings) builder;
  /// Test injection only; production uses the fixed public read-only endpoint.
  final Future<String?> Function()? loader;
  const StudioUiHost({
    super.key,
    required this.product,
    required this.builder,
    this.loader,
  });

  static StudioUiSettings of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_StudioUiScope>()?.settings ??
      const StudioUiSettings.defaults();

  @override
  State<StudioUiHost> createState() => _StudioUiHostState();
}

class _StudioUiHostState extends State<StudioUiHost>
    with WidgetsBindingObserver {
  StudioUiSettings _settings = const StudioUiSettings.defaults();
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
      final raw = await (widget.loader ?? fetchPublishedStudioUi)();
      if (raw == null || !mounted) return;
      final next = StudioUiSettings.parse(raw, widget.product);
      if (next.revision <= _settings.revision) return; // reject rollback/replay
      setState(() => _settings = next);
    } catch (_) {
      // Retain the last validated settings in memory; defaults on cold start.
    } finally {
      _fetching = false;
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
    child: Builder(builder: (context) => widget.builder(context, _settings)),
  );
}

class _StudioUiScope extends InheritedWidget {
  final StudioUiSettings settings;
  const _StudioUiScope({required this.settings, required super.child});
  @override
  bool updateShouldNotify(_StudioUiScope oldWidget) =>
      oldWidget.settings != settings;
}
