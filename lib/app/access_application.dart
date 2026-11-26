import 'dart:async';

import 'package:flutter/services.dart' show HardwareKeyboard, KeyEvent;
import 'package:flutter/widgets.dart'
    as fw
    show AppLifecycleState, WidgetsBindingObserver;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/data/app_database.dart';
import '../features/access/data/local_access_service.dart';
import '../features/access/domain/commercial_access.dart';
import '../features/access/presentation/access_controller.dart';
import '../features/access/presentation/access_screen.dart';
import '../features/app_settings/presentation/app_preferences_controller.dart';
import '../features/catalog/data/product_image_store.dart';
import '../features/regional/domain/country_pack_catalog.dart';
import '../l10n/generated/app_localizations.dart';
import 'kiosk_app.dart';
import 'providers.dart';
import 'workspace_access_controls.dart';

enum _AccessView { workspace, account, locked, unavailable }

/// Own the process-local authentication and the commercial database separately
/// from the session's provider container and Navigator. Never retain privileged
/// provider caches or routes across a lock or a change of operator.
final class AccessApplication extends StatefulWidget {
  const AccessApplication({
    required this.service,
    required this.database,
    required this.preferences,
    required this.catalog,
    required this.startedAt,
    this.prepareImages = prepareProductImageStore,
    super.key,
  });

  final LocalAccessService? service;
  final AppDatabase database;
  final AppPreferencesController preferences;
  final CountryPackCatalog catalog;
  final int startedAt;
  final Future<ProductImageStore> Function(AppDatabase) prepareImages;

  @override
  State<AccessApplication> createState() => _AccessApplicationState();
}

final class _AccessApplicationState extends State<AccessApplication>
    with fw.WidgetsBindingObserver {
  // Lazy and process-scoped: a new session must not repeat the orphan sweep.
  late final _productImages = widget.prepareImages(widget.database);
  AccessController? _controller;
  late final _controls = WorkspaceAccessControls(
    openAccount: _openAccount,
    lock: _lock,
    onMaintenanceFinished: _maintenanceFinished,
  );
  late _AccessView _view;
  late CommercialAccess _scope;
  var _generation = 0;
  var _management = false;
  var _transitioning = false;
  var _wasEnabled = false;
  var _idlePending = false;

  @override
  void initState() {
    super.initState();
    final service = widget.service;
    if (service != null) {
      _controller = AccessController(service, onIdle: _idle);
      _controller!.addListener(_changed);
      _wasEnabled = _controller!.enabled;
    }
    _view = _desiredView();
    _scope = _newScope();
    HardwareKeyboard.instance.addHandler(_keyboard);
    WidgetsBinding.instance.addObserver(this);
  }

  _AccessView _desiredView() {
    final controller = _controller;
    if (controller == null || controller.unavailable) {
      return _AccessView.unavailable;
    }
    if (_management) return _AccessView.account;
    if (controller.enabled && controller.operator == null) {
      return _AccessView.locked;
    }
    return _AccessView.workspace;
  }

  CommercialAccess _newScope() {
    if (_view != _AccessView.workspace) return const CommercialAccess.locked();
    final controller = _controller!;
    if (controller.enabled) return controller.commercialScope();
    final generation = _generation;
    return CommercialAccess.unprotectedSession(
      () =>
          mounted &&
          _generation == generation &&
          _view == _AccessView.workspace &&
          !controller.enabled &&
          !controller.unavailable,
    );
  }

  void _syncView() {
    final desired = _desiredView();
    if (desired == _view) return;
    _controller?.revokeCommercialScope();
    _generation++;
    _view = desired;
    _idlePending = false;
    _scope = _newScope();
  }

  void _changed() {
    if (!mounted) return;
    final controller = _controller!;
    setState(() {
      if ((controller.enabled && controller.operator == null) ||
          (_wasEnabled && !controller.enabled)) {
        _management = false;
      }
      _wasEnabled = controller.enabled;
      if (controller.operator == null) _idlePending = false;
      _syncView();
    });
    if (_idlePending && !controller.busy && !_controls.maintenanceBusy) {
      scheduleMicrotask(() {
        if (mounted && _idlePending) _idle();
      });
    }
  }

  bool _keyboard(KeyEvent event) {
    return !_activity();
  }

  Future<bool> _openAccount() => _leaveWorkspace(account: true);
  Future<bool> _lock() => _leaveWorkspace(account: false);

  bool _activity() {
    if (_idlePending || _transitioning) return false;
    return _controller?.activity() ?? true;
  }

  @override
  void didChangeAppLifecycleState(fw.AppLifecycleState state) {
    if (state == fw.AppLifecycleState.resumed) {
      _controller?.checkIdle();
    }
  }

  Future<bool> _leaveWorkspace({
    required bool account,
    bool automatic = false,
  }) async {
    final controller = _controller;
    if (!mounted ||
        controller == null ||
        controller.busy ||
        _transitioning ||
        _controls.maintenanceBusy ||
        _view != _AccessView.workspace ||
        (account && controller.enabled && !controller.canManage) ||
        (!account && !controller.enabled)) {
      return false;
    }
    setState(() => _transitioning = true);
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      final prepare = _controls.prepare;
      if (prepare != null) {
        final ready = await prepare(automatic);
        if (!ready && !automatic) {
          return false;
        }
      }
      // Drain already scheduled database transactions before revoking the
      // identity. No new UI input is accepted during this transition.
      await widget.database.transaction(() async {
        if (!mounted ||
            _view != _AccessView.workspace ||
            _controls.maintenanceBusy) {
          return;
        }
        if (account) {
          setState(() {
            _management = true;
            _syncView();
          });
        } else {
          controller.lock();
        }
      });
      return _view != _AccessView.workspace;
    } catch (_) {
      // If the database is unavailable during an automatic lock, do not
      // leave an unattended authenticated workspace accessible.
      if (automatic && mounted) controller.lock();
      return false;
    } finally {
      if (mounted) setState(() => _transitioning = false);
    }
  }

  void _backFromAccount() {
    final controller = _controller;
    if (controller == null || controller.busy || controller.unavailable) return;
    if (!controller.enabled) controller.lock();
    setState(() {
      _management = false;
      _syncView();
    });
    controller.activity();
  }

  void _idle() {
    final controller = _controller;
    if (controller == null || controller.operator == null) return;
    if (!_idlePending) setState(() => _idlePending = true);
    if (controller.busy || _controls.maintenanceBusy) {
      controller.retryIdle();
      return;
    }
    if (_view != _AccessView.workspace) {
      controller.lock();
      return;
    }
    unawaited(
      _leaveWorkspace(account: false, automatic: true).then((locked) {
        if (!locked && mounted) controller.retryIdle();
      }),
    );
  }

  void _maintenanceFinished() {
    if (mounted && _idlePending) _idle();
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_keyboard);
    WidgetsBinding.instance.removeObserver(this);
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_changed);
      final settled = controller.settled;
      controller.dispose();
      unawaited(settled.then((_) => widget.service!.close()));
    }
    unawaited(widget.database.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final home = switch (_view) {
      _AccessView.workspace => null,
      _AccessView.unavailable => const _AccessUnavailable(),
      _AccessView.account || _AccessView.locked => AccessScreen(
        controller: controller!,
        production: true,
        onBack: _view == _AccessView.account ? _backFromAccount : null,
      ),
    };
    final shielding =
        _transitioning || (_idlePending && !_controls.maintenanceBusy);
    return Listener(
      onPointerDown: (_) => _activity(),
      onPointerSignal: (_) => _activity(),
      child: ExcludeFocus(
        excluding: shielding,
        child: AbsorbPointer(
          absorbing: shielding,
          child: ProviderScope(
            key: ValueKey(_generation),
            overrides: [
              applicationStartedAtProvider.overrideWithValue(widget.startedAt),
              countryPackCatalogProvider.overrideWithValue(widget.catalog),
              appPreferencesControllerProvider.overrideWithValue(
                widget.preferences,
              ),
              appDatabaseProvider.overrideWithValue(widget.database),
              productImageStoreProvider.overrideWith((ref) => _productImages),
              commercialAccessProvider.overrideWithValue(_scope),
              ownerApprovalControllerProvider.overrideWithValue(controller),
              workspaceAccessControlsProvider.overrideWithValue(_controls),
            ],
            child: KioskApp(home: home, transitioning: shielding),
          ),
        ),
      ),
    );
  }
}

final class _AccessUnavailable extends StatelessWidget {
  const _AccessUnavailable();

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.lock_outline, size: 48),
              const SizedBox(height: 20),
              Text(
                AppLocalizations.of(context)!.accessUnavailable,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
