import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/owner_approval_dialog.dart';
import '../../../app/providers.dart';
import '../../../app/documents/receipt_actions.dart';
import '../../../app/widgets/cash_access_notice.dart';
import '../../../core/presentation/money_display.dart';
import '../../../core/data/uuid_v7_generator.dart';
import '../../../core/domain/quantity.dart';
import '../../../app/widgets/catalog_pager.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../app/widgets/search_shortcuts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../access/domain/access_policy.dart';
import '../../settings/domain/store_configuration.dart';
import '../domain/draft_cart.dart';
import '../domain/price_calculation.dart';
import '../domain/saved_draft.dart';
import '../domain/sales_repository.dart';
import '../domain/sale_receipt_code.dart';
import 'widgets/checkout_dialog.dart';
import '../../promotions/domain/promotion_rule.dart';
import '../../taxes/domain/tax_rule.dart';
import 'coupon_dialog.dart';
import 'pos_scan_queue.dart';
import 'cart_adjustment_dialogs.dart';
import 'widgets/draft_cart_panel.dart';
import 'widgets/measured_quantity_dialog.dart';
import 'widgets/pos_product_card.dart';
import 'widgets/save_cart_dialog.dart';
import 'widgets/saved_carts_button.dart';
import 'widgets/saved_carts_panel.dart';

/// Fast-selling workspace. Catalog administration has its own screen.
/// Checkout consumes a durable draft through the local recovery workflow.
final class PosWorkspaceScreen extends ConsumerStatefulWidget {
  const PosWorkspaceScreen({
    required this.store,
    required this.onManageProducts,
    required this.active,
    this.onOpenCash,
    this.onOpenHistory,
    super.key,
  });

  final StoreConfiguration store;
  final VoidCallback onManageProducts;
  final bool active;
  final VoidCallback? onOpenCash, onOpenHistory;

  @override
  ConsumerState<PosWorkspaceScreen> createState() => PosWorkspaceScreenState();
}

final class PosWorkspaceScreenState extends ConsumerState<PosWorkspaceScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  late final ValueNotifier<DraftCart> _cart;
  Timer? _searchDebounce;
  String _query = '';
  String? _categoryId;
  static const int _pageSize = 60;
  int _offset = 0;
  final ValueNotifier<String?> _couponCode = ValueNotifier(null);
  // The compact cart is a separate route, not rebuilt by this screen's setState.
  final ValueNotifier<bool> _busyNotifier = ValueNotifier(false);
  SavedDraft? _activeDraft;
  List<SavedDraft> _parkedDrafts = const [];
  int _parkedCount = 0;
  int _parkedOffset = 0;
  static const int _parkedPageSize = 30;
  bool _parkedLoading = false;
  final _scans = PosScanQueue();
  int _searchRevision = 0;
  bool _quantityDialogOpen = false;
  Future<void> _writes = Future<void>.value();
  bool _draftReady = false;
  bool _draftLoading = true;
  int _pendingWrites = 0;
  bool get _draftSaving => _pendingWrites != 0;
  bool get _productAddBusy =>
      _scans.busy || _parkedLoading || _quantityDialogOpen || _checkoutOpen;
  bool get _cartBusy => _draftSaving || _productAddBusy;
  bool _showSavedCarts = false;
  bool _checkoutOpen = false;
  late final int _startedAt;
  int? _acknowledgedSession;

  void _operationStateChanged(VoidCallback update) {
    if (!mounted) return;
    setState(update);
    _busyNotifier.value = _cartBusy;
  }

  void _movePage(int direction) {
    setState(() => _offset += _pageSize * direction);
  }

  @override
  void initState() {
    super.initState();
    _startedAt = ref.read(applicationStartedAtProvider);
    _cart = ValueNotifier(
      DraftCart(currency: ref.read(countryPackProvider).currency),
    );
    unawaited(_loadDrafts());
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusSearch());
  }

  /// Currency maintenance must not race queued POS writes. The database
  /// revalidates persisted drafts and pending checkout again at confirmation.
  Future<bool> readyForCurrencyChange() async {
    if (_scans.busy || _quantityDialogOpen || _parkedLoading) return false;
    await _writes;
    return mounted &&
        _draftReady &&
        !_draftLoading &&
        !_draftSaving &&
        !_scans.busy &&
        !_quantityDialogOpen &&
        !_parkedLoading &&
        !_checkoutOpen;
  }

  /// Session transitions must drain queued cart writes, but a failed draft
  /// read must not prevent the operator from locking the application.
  Future<bool> readyForAccessChange({bool allowPendingCheckout = false}) async {
    if (!allowPendingCheckout &&
        (_scans.busy || _quantityDialogOpen || _parkedLoading)) {
      return false;
    }
    // Automatic locking must not wait for a measured-quantity dialog to be
    // answered. Invalidate unadmitted scans; drain already admitted writes.
    if (allowPendingCheckout) _scans.cancelPending();
    await _writes;
    return mounted &&
        !_draftSaving &&
        (allowPendingCheckout ||
            (!_checkoutOpen &&
                !_scans.busy &&
                !_parkedLoading &&
                !_quantityDialogOpen));
  }

  Future<void> _loadDrafts() async {
    if (mounted) setState(() => _draftLoading = true);
    try {
      final repository = ref.read(draftRepositoryProvider);
      final currency = ref.read(countryPackProvider).currency;
      final active = await repository.loadActive(widget.store.id, currency);
      final parkedCount = await repository.countParked(widget.store.id);
      if (!mounted) return;
      _activeDraft = active;
      _parkedCount = parkedCount;
      _parkedOffset = 0;
      _parkedDrafts = const [];
      _showSavedCarts = false;
      _cart.value = active?.cart ?? DraftCart(currency: currency);
      _couponCode.value = active?.couponCode;
      setState(() {
        _draftReady = true;
        _draftLoading = false;
      });
    } on Object {
      if (mounted) {
        setState(() {
          _draftReady = false;
          _draftLoading = false;
        });
      }
    }
  }

  Future<bool> _queueWrite(Future<void> Function() operation) {
    if (!mounted ||
        !_draftReady ||
        _checkoutOpen ||
        _activeDraft?.checkoutLocked == true) {
      return Future.value(false);
    }
    if (_pendingWrites >= 64) {
      _showScanMessage(AppLocalizations.of(context)!.posQueueFull);
      return Future.value(false);
    }
    if (_pendingWrites++ == 0) _operationStateChanged(() {});
    final result = _writes.then((_) async {
      try {
        if (!mounted || !_draftReady || _activeDraft?.checkoutLocked == true) {
          return false;
        }
        await operation();
        return true;
      } on Object {
        if (mounted) _showDraftError();
        return false;
      } finally {
        _pendingWrites--;
        if (!_draftSaving) _operationStateChanged(() {});
      }
    });
    // Serialize writes even when an operation fails. Callers receive its
    // success result, while later operations can still use the queue.
    _writes = result.then<void>((_) {});
    return result;
  }

  Future<void> _persistDraft(DraftCart cart, String? couponCode) async {
    final now = DateTime.now().toUtc().millisecondsSinceEpoch;
    final previous = _activeDraft;
    final saved = await ref
        .read(draftRepositoryProvider)
        .saveActive(
          SavedDraft(
            id: previous?.id ?? const UuidV7Generator().next(),
            storeId: widget.store.id,
            title: previous?.title ?? 'Draft',
            status: DraftStatus.active,
            cart: cart,
            couponCode: couponCode,
            createdAtUtcMs: previous?.createdAtUtcMs ?? now,
            updatedAtUtcMs: now,
            rowVersion: previous?.rowVersion ?? 0,
          ),
        );
    if (!mounted) return;
    _activeDraft = saved;
    _cart.value = cart;
    _couponCode.value = couponCode;
    setState(() {});
  }

  void _updateDraft(
    DraftCart Function(DraftCart) change, {
    String? couponCode,
    bool keepCoupon = true,
  }) {
    if (!_draftReady || _cartBusy) return;
    unawaited(
      _queueWrite(() async {
        final next = change(_cart.value);
        await _persistDraft(next, keepCoupon ? _couponCode.value : couponCode);
      }),
    );
  }

  void _openSaveCart() {
    if (!_draftReady || _cartBusy || _cart.value.isEmpty) {
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    final initialName = l10n.parkedDraftDefault(_parkedCount + 1);
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialogContext) =>
            SaveCartDialog(initialName: initialName, onSave: _parkDraft),
      ).then((_) {
        if (mounted) _focusSearch();
      }),
    );
  }

  Future<SaveCartOutcome> _parkDraft(String title) async {
    if (!_draftReady || _cartBusy) return SaveCartOutcome.failed;
    final trimmed = title.trim();
    if (trimmed.isEmpty ||
        trimmed.length > 120 ||
        RegExp(r'[\x00-\x1F\x7F]').hasMatch(trimmed)) {
      return SaveCartOutcome.invalidName;
    }
    final saved = await _queueWrite(() async {
      final draft = _activeDraft;
      if (draft == null || draft.cart.isEmpty) {
        throw StateError('No cart available to save');
      }
      await ref
          .read(draftRepositoryProvider)
          .park(draft, trimmed, DateTime.now().toUtc().millisecondsSinceEpoch);
      if (!mounted) return;
      _activeDraft = null;
      _cart.value = DraftCart(currency: _cart.value.currency);
      _couponCode.value = null;
      setState(() {
        _parkedCount++;
        _parkedDrafts = const [];
        _showSavedCarts = false;
      });
    });
    if (saved && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context)!.savedCartSuccess)),
      );
      // A failed list read must not report a successful park as a failed write.
      await _openSavedCarts();
    }
    return saved ? SaveCartOutcome.saved : SaveCartOutcome.failed;
  }

  void _closeSavedCarts() {
    setState(() {
      _showSavedCarts = false;
      _parkedDrafts = const [];
      _parkedOffset = 0;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusSearch());
  }

  Future<void> _toggleSavedCarts() async {
    if (_cartBusy) return;
    if (_showSavedCarts) {
      _closeSavedCarts();
      return;
    }
    await _openSavedCarts();
  }

  Future<void> _openSavedCarts({int offset = 0}) async {
    if (_parkedLoading) return;
    _operationStateChanged(() => _parkedLoading = true);
    try {
      final repository = ref.read(draftRepositoryProvider);
      final storeId = widget.store.id;
      final currency = _cart.value.currency;
      final count = await repository.countParked(storeId);
      if (!mounted) return;
      final last = count == 0
          ? 0
          : ((count - 1) ~/ _parkedPageSize) * _parkedPageSize;
      final pageOffset = offset > last ? last : offset;
      final parked = await repository.listParked(
        storeId,
        currency,
        offset: pageOffset,
        limit: _parkedPageSize,
      );
      if (!mounted) return;
      setState(() {
        _parkedDrafts = parked;
        _parkedCount = count;
        _parkedOffset = pageOffset;
        _showSavedCarts = true;
      });
    } on Object {
      if (mounted) {
        _closeSavedCarts();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.draftLoadFailed),
          ),
        );
      }
    } finally {
      _operationStateChanged(() => _parkedLoading = false);
    }
  }

  Future<bool> _resumeSavedCart(SavedDraft draft) async {
    if (_cartBusy || !_cart.value.isEmpty) return false;
    return _queueWrite(() async {
      if (!_cart.value.isEmpty) {
        throw StateError('An active cart must be empty before resuming');
      }
      final active = await ref
          .read(draftRepositoryProvider)
          .resume(
            draft,
            emptyActive: _activeDraft,
            updatedAtUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
          );
      if (!mounted) return;
      _activeDraft = active;
      _cart.value = active.cart;
      _couponCode.value = active.couponCode;
      setState(() {
        _parkedCount--;
        _parkedDrafts = const [];
        _parkedOffset = 0;
        _showSavedCarts = false;
      });
    });
  }

  Future<bool> _discardSavedCart(SavedDraft draft) async {
    if (_cartBusy) return false;
    final discarded = await _queueWrite(() async {
      await ref.read(draftRepositoryProvider).discard(draft);
      if (!mounted) return;
      setState(() {
        _parkedDrafts = _parkedDrafts
            .where((item) => item.id != draft.id)
            .toList();
        _parkedCount--;
      });
    });
    if (discarded && mounted) {
      // Fill the current page or return to the previous page after deleting
      // the final row. A refresh failure never reverses a committed deletion.
      await _openSavedCarts(offset: _parkedOffset);
    }
    return discarded;
  }

  void _showDraftError() =>
      _showScanMessage(AppLocalizations.of(context)!.draftSaveFailed);

  Future<void> _repriceLine(DraftCartLine line) async {
    if (_cartBusy) return;
    try {
      final current = await ref
          .read(catalogRepositoryProvider)
          .findSellableById(line.productId);
      if (!mounted) return;
      final l10n = AppLocalizations.of(context)!;
      if (current == null ||
          current.unit != line.unit ||
          current.price.currency != line.unitPrice.currency) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.repriceUnavailable)));
        return;
      }
      if (current.price == line.unitPrice) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(l10n.priceAlreadyCurrent)));
        return;
      }
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.updateLinePrice),
          content: Text(
            l10n.repriceConfirmation(
              MoneyDisplay.of(context).format(line.unitPrice),
              MoneyDisplay.of(context).format(current.price),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.applyChanges),
            ),
          ],
        ),
      );
      if (confirmed == true && mounted) {
        _updateDraft((cart) => cart.repriceLine(current));
      }
    } on Object {
      if (mounted) _showDraftError();
    }
  }

  void _focusSearch() {
    if (!mounted || !widget.active || _showSavedCarts || _scans.busy) {
      return;
    }
    // Never pull focus out of an open dialog or bottom sheet.
    final route = ModalRoute.of(context);
    if (route != null && !route.isCurrent) return;
    _searchFocus.requestFocus();
    _searchController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _searchController.text.length,
    );
  }

  @override
  void didUpdateWidget(covariant PosWorkspaceScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusSearch();
      });
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _scans.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    _cart.dispose();
    _couponCode.dispose();
    _busyNotifier.dispose();
    super.dispose();
  }

  void _searchChanged(String text) {
    _searchRevision++;
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 140), () {
      if (mounted) {
        setState(() {
          _query = text.trim();
          _offset = 0;
        });
      }
    });
  }

  Future<void> _searchSubmitted(String text) async {
    _searchDebounce?.cancel();
    final code = text.trim();
    final revision = ++_searchRevision;
    if (code.isEmpty) {
      setState(() {
        _query = '';
        _offset = 0;
      });
      return;
    }
    if (!widget.active ||
        _showSavedCarts ||
        !_draftReady ||
        _checkoutOpen ||
        _parkedLoading ||
        _quantityDialogOpen ||
        _activeDraft?.checkoutLocked == true) {
      _showScanMessage(AppLocalizations.of(context)!.posQueueBusy);
      return;
    }
    if (SaleReceiptCode.decode(code) != null) {
      _searchController.clear();
      setState(() {
        _query = '';
        _offset = 0;
      });
      _showScanMessage(AppLocalizations.of(context)!.receiptScanHint);
      return;
    }
    final result = _scans.submit(
      (current) => _processScan(code, revision, current),
    );
    if (result == null) {
      // Leave rejected input visible and selected for an explicit retry.
      _searchController.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _searchController.text.length,
      );
      _showScanMessage(AppLocalizations.of(context)!.posQueueFull);
      return;
    }
    // Capture and clear synchronously: the next scanner keystroke must never
    // be appended to a code still waiting for SQLite or a cart write.
    _searchController.clear();
    setState(() {
      _query = '';
      _offset = 0;
    });
    try {
      await result;
    } finally {
      if (mounted && !_scans.busy) {
        _operationStateChanged(() {});
        if (_searchController.text.isEmpty) {
          WidgetsBinding.instance.addPostFrameCallback((_) => _focusSearch());
        }
      }
    }
  }

  Future<void> _processScan(
    String code,
    int revision,
    bool Function() current,
  ) async {
    if (!mounted || !current()) return;
    try {
      final matching = await ref.read(catalogBarcodeLookupProvider)(code);
      if (!mounted || !current()) return;
      if (matching != null) {
        await _addToCart(matching, scanCurrent: current);
      } else if (_searchRevision == revision &&
          _searchController.text.isEmpty &&
          widget.active) {
        // Enter can also submit a manual product search. Restore only this
        // input if no newer edit or submission has superseded it.
        _searchController.value = TextEditingValue(
          text: code,
          selection: TextSelection(baseOffset: 0, extentOffset: code.length),
        );
        setState(() {
          _query = code;
          _offset = 0;
        });
        _focusSearchAfterScan();
      } else {
        _showScanMessage(
          '${AppLocalizations.of(context)!.noSearchResults} $code',
        );
      }
    } on Object {
      if (mounted && current()) {
        if (_searchRevision == revision &&
            _searchController.text.isEmpty &&
            widget.active) {
          _searchController.value = TextEditingValue(
            text: code,
            selection: TextSelection(baseOffset: 0, extentOffset: code.length),
          );
          _focusSearchAfterScan();
        }
        _showScanMessage(
          '${AppLocalizations.of(context)!.catalogLoadFailed} $code',
        );
      }
    }
  }

  void _focusSearchAfterScan() {
    if (widget.active &&
        !_showSavedCarts &&
        ModalRoute.of(context)?.isCurrent == true) {
      _searchFocus.requestFocus();
    }
  }

  void _showScanMessage(String message) {
    final messenger = ScaffoldMessenger.of(context);
    // Bound feedback as well as input; a burst of failures must not enqueue
    // minutes of snackbars that no longer describe the current operation.
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
      ),
    );
  }

  Future<void> _chooseCategory(List<ProductCategory> categories) async {
    final selection = await showDialog<CategorySelection>(
      context: context,
      builder: (context) => CategoryPickerDialog(
        categories: categories,
        selectedCategoryId: _categoryId,
        forProduct: false,
      ),
    );
    if (selection != null && mounted) {
      setState(() {
        _categoryId = selection.categoryId;
        _offset = 0;
      });
      _focusSearch();
    }
  }

  Future<void> _addToCart(
    CatalogItem item, {
    bool Function()? scanCurrent,
  }) async {
    if (!_draftReady ||
        _checkoutOpen ||
        _parkedLoading ||
        _activeDraft?.checkoutLocked == true ||
        _quantityDialogOpen ||
        (scanCurrent == null && _scans.busy)) {
      return;
    }
    final searchRevision = _searchRevision;
    if (!item.canSell) {
      _showStockError();
      return;
    }
    ExactQuantity? exact;
    if (item.unit != QuantityUnit.each) {
      if (!widget.active) {
        _showScanMessage(AppLocalizations.of(context)!.posQueueBusy);
        return;
      }
      _operationStateChanged(() => _quantityDialogOpen = true);
      try {
        exact = await _askMeasuredQuantity(item.unit);
      } finally {
        _operationStateChanged(() => _quantityDialogOpen = false);
      }
      if (!mounted || exact == null) return;
    }
    if (scanCurrent != null && !scanCurrent()) return;
    final requested = exact;
    await _queueWrite(() async {
      final cart = _cart.value;
      final previous = cart.lines[item.id];
      final steps = requested?.steps ?? item.unit.scale;
      final quantity = (previous?.quantity ?? 0) + steps;
      if (!await _hasStock(item.id, item.unit, quantity)) {
        if (mounted) _showStockError();
        return;
      }
      if (!mounted) return;
      await _persistDraft(cart.add(item, steps: steps), _couponCode.value);
      if (mounted &&
          widget.active &&
          ref.read(appPreferencesControllerProvider).value.posSoundEnabled) {
        unawaited(ref.read(posSoundProvider).play());
      }
    });
    if (!mounted) return;
    if (scanCurrent == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _searchRevision == searchRevision) _focusSearch();
      });
    } else if (requested != null && scanCurrent()) {
      _focusSearchAfterScan();
    }
  }

  Future<bool> _hasStock(String id, QuantityUnit unit, int quantity) async {
    final current = await ref.read(catalogStockLookupProvider)(id);
    return current != null &&
        current.canSell &&
        current.unit == unit &&
        current.availableSteps >= quantity;
  }

  void _showStockError() {
    _showScanMessage(AppLocalizations.of(context)!.insufficientStock);
  }

  Future<ExactQuantity?> _askMeasuredQuantity(QuantityUnit unit) =>
      showDialog<ExactQuantity>(
        context: context,
        builder: (context) => MeasuredQuantityDialog(unit: unit),
      );

  void _changeQuantity(String id, int quantity) {
    if (_cartBusy) return;
    unawaited(
      _queueWrite(() async {
        final cart = _cart.value;
        final line = cart.lines[id];
        if (line == null) return;
        if (quantity > line.quantity &&
            !await _hasStock(id, line.unit, quantity)) {
          if (mounted) _showStockError();
          return;
        }
        if (!mounted) return;
        await _persistDraft(cart.withQuantity(id, quantity), _couponCode.value);
      }),
    );
  }

  bool get _canProposeDiscount {
    final access = ref.read(commercialAccessProvider);
    return access.allows(AccessAction.manualDiscount) ||
        (ref.read(ownerApprovalControllerProvider) != null &&
            access.canRequest(AccessAction.manualDiscount));
  }

  Future<void> _editCartLine(DraftCartLine line) async {
    if (_cartBusy) return;
    final adjustment = await showDialog<CartLineAdjustment>(
      context: context,
      builder: (context) => CartLineAdjustmentDialog(
        line: line,
        allowDiscount: _canProposeDiscount,
      ),
    );
    if (!mounted || adjustment == null) return;
    try {
      await _queueWrite(() async {
        final cart = _cart.value;
        final current = cart.lines[line.productId];
        if (current == null) return;
        if (adjustment.quantity > current.quantity &&
            !await _hasStock(
              line.productId,
              current.unit,
              adjustment.quantity,
            )) {
          if (mounted) _showStockError();
          return;
        }
        if (!mounted) return;
        await _persistDraft(
          cart.withLineOptions(
            line.productId,
            quantity: adjustment.quantity,
            discount: _canProposeDiscount
                ? adjustment.discount
                : current.discount,
          ),
          _couponCode.value,
        );
      });
    } on RangeError {
      _showCartAdjustmentError();
    } on StateError {
      _showCartAdjustmentError();
    }
  }

  Future<void> _editOrderDiscount() async {
    if (_cartBusy || !_canProposeDiscount) {
      return;
    }
    final discount = await showDialog<DiscountRate>(
      context: context,
      builder: (context) =>
          CartDiscountDialog(initial: _cart.value.orderDiscount),
    );
    if (!mounted || discount == null || !_canProposeDiscount) {
      return;
    }
    try {
      _updateDraft((cart) => cart.withOrderDiscount(discount));
    } on RangeError {
      _showCartAdjustmentError();
    }
  }

  void _showCartAdjustmentError() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(AppLocalizations.of(context)!.invalidCartAdjustment),
      ),
    );
  }

  Future<void> _confirmClearCart() async {
    if (_cartBusy) return;
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.clearCart),
        content: Text(l10n.clearCartConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.clearCart),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _updateDraft((cart) => cart.clear(), keepCoupon: false);
    }
  }

  Future<void> _applyCoupon() async {
    if (_cartBusy) return;
    final code = await showDialog<String>(
      context: context,
      builder: (context) => const CouponDialog(),
    );
    if (!mounted || code == null) {
      return;
    }
    List<PromotionRule> rules;
    try {
      rules = await ref.read(promotionRulesProvider.future);
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context)!.promoFailed)),
        );
      }
      return;
    }
    if (!mounted) {
      return;
    }
    final quote = PromotionEngine.quote(
      _cart.value,
      rules,
      couponCode: code,
      nowUtcMs: DateTime.now().toUtc().millisecondsSinceEpoch,
    );
    if (quote.rule == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.promoNotAvailable),
        ),
      );
      return;
    }
    _updateDraft((cart) => cart, couponCode: code, keepCoupon: false);
  }

  void _removeCoupon() => _updateDraft((cart) => cart, keepCoupon: false);

  Future<void> _openCheckout() async {
    if (_cartBusy || !_draftReady || _cart.value.isEmpty) return;
    _operationStateChanged(() => _checkoutOpen = true);
    var registered = false;
    RecordedSale? completedSale;
    try {
      await _writes;
      if (!mounted || !widget.active) return;
      // Existing durable checkouts must be recoverable even if no drawer was
      // used by an older version. New checkouts always require an open drawer.
      if (_activeDraft?.checkoutLocked != true) {
        if (_cart.value.hasManualDiscounts && !_canProposeDiscount) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.accessDiscountBlocked,
              ),
            ),
          );
          return;
        }
        final access = await ref.refresh(cashAccessProvider.future);
        if (!mounted ||
            !widget.active ||
            access.openCurrency != access.baseCurrency ||
            access.pendingReturnSaleId != null ||
            access.pendingCheckout) {
          return;
        }
      }
      final sales = ref.read(salesRepositoryProvider);
      final checkout = ref.read(checkoutRepositoryProvider);
      final scope = ref.read(commercialAccessProvider);
      final approvalPrompt = scope.canRequest(AccessAction.manualDiscount)
          ? ownerApprovalPrompt(
              context,
              scope,
              ref.read(ownerApprovalControllerProvider),
            )
          : null;
      registered =
          await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (context) => CheckoutDialog(
              storeId: widget.store.id,
              sales: sales,
              checkout: checkout,
              customers: ref.read(customerRepositoryProvider),
              discountApprovalPrompt: approvalPrompt,
              onCompleted: (sale) => completedSale = sale,
            ),
          ) ==
          true;
    } on Object {
      if (mounted) _showDraftError();
    } finally {
      if (mounted) {
        await _loadDrafts();
        if (mounted) {
          _operationStateChanged(() => _checkoutOpen = false);
          _focusSearch();
          if (registered && completedSale != null) {
            unawaited(offerCompletedSaleReceipt(context, completedSale!));
          } else if (registered) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(AppLocalizations.of(context)!.checkoutRegistered),
              ),
            );
          }
        }
      }
    }
  }

  void _showCart() {
    if (_cartBusy) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 470),
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.84,
          child: Consumer(
            builder: (context, ref, child) {
              final taxState = ref.watch(taxRulesProvider);
              final taxData = taxState.value;
              final promotions =
                  ref.watch(promotionRulesProvider).value ??
                  const <PromotionRule>[];
              return ValueListenableBuilder<bool>(
                valueListenable: _busyNotifier,
                builder: (context, busy, child) =>
                    ValueListenableBuilder<String?>(
                      valueListenable: _couponCode,
                      builder: (context, code, child) => DraftCartPanel(
                        cart: _cart,
                        onQuantityChanged: _changeQuantity,
                        onLineEdit: _editCartLine,
                        onOrderDiscountEdit: _canProposeDiscount
                            ? _editOrderDiscount
                            : null,
                        onRemoveManualDiscounts:
                            !ref
                                    .read(commercialAccessProvider)
                                    .allows(AccessAction.manualDiscount) &&
                                _activeDraft?.checkoutLocked != true
                            ? () => _updateDraft(
                                (cart) => cart.withoutManualDiscounts(),
                              )
                            : null,
                        onClear: _confirmClearCart,
                        showClose: true,
                        onSave: _openSaveCart,
                        busy: busy,
                        promotionRules: promotions,
                        taxRules: taxData ?? const <TaxRule>[],
                        taxRulesReady: taxData != null && !taxState.hasError,
                        couponCode: code,
                        onCouponApply: _applyCoupon,
                        onCouponClear: _removeCoupon,
                        onReprice: _repriceLine,
                        onCheckout: _checkoutOpen
                            ? null
                            : () {
                                Navigator.of(context).pop();
                                unawaited(_openCheckout());
                              },
                      ),
                    ),
              );
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Keep the draft and write queue alive without rendering or watching a hidden catalog.
    if (!widget.active) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    if (!_draftReady) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: _draftLoading
                ? const CircularProgressIndicator()
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded, size: 40),
                      const SizedBox(height: 12),
                      Text(l10n.draftLoadFailed, textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _loadDrafts,
                        icon: const Icon(Icons.refresh),
                        label: Text(l10n.retry),
                      ),
                    ],
                  ),
          ),
        ),
      );
    }
    if (_activeDraft?.checkoutLocked == true) {
      return Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.receipt_long_outlined, size: 40),
                  const SizedBox(height: 16),
                  Text(
                    l10n.checkoutRecovery,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(l10n.checkoutRecoveryHint, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  FilledButton(
                    key: const Key('checkout-recover'),
                    onPressed: _checkoutOpen ? null : _openCheckout,
                    child: Text(l10n.checkoutResume),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    final accessState = ref.watch(cashAccessProvider);
    // Keep the previously rendered workspace during checkout preflight.
    // The fresh result is still awaited and validated before opening checkout.
    if (accessState.isLoading && (!_checkoutOpen || !accessState.hasValue)) {
      return const Center(child: CircularProgressIndicator());
    }
    final access = accessState.value;
    if (accessState.hasError || access == null) {
      return CashAccessNotice(
        title: l10n.cashAccessUnavailable,
        description: l10n.cashAccessUnavailableHelp,
        actionLabel: l10n.retry,
        icon: Icons.refresh,
        onAction: () => ref.invalidate(cashAccessProvider),
      );
    }
    if (access.pendingReturnSaleId != null) {
      return CashAccessNotice(
        title: l10n.cashAccessPendingReturn,
        description: l10n.returnPendingOther,
        actionLabel: l10n.salesHistoryTitle,
        icon: Icons.history,
        onAction: widget.onOpenHistory,
      );
    }
    if (access.pendingCheckout) {
      return CashAccessNotice(
        title: l10n.checkoutRecovery,
        description: l10n.checkoutRecoveryHint,
        actionLabel: l10n.retry,
        icon: Icons.receipt_long_outlined,
        onAction: () {
          ref.invalidate(cashAccessProvider);
          unawaited(_loadDrafts());
        },
      );
    }
    if (access.openCurrency != access.baseCurrency) {
      return CashAccessNotice(
        key: const Key('pos-cash-closed'),
        title: l10n.cashClosed,
        description: l10n.posCashClosedHelp,
        actionLabel: l10n.cashAccessGoToCash,
        onAction: widget.onOpenCash,
      );
    }
    final openedAt = access.sessionOpenedAt;
    final categoryState = _showSavedCarts
        ? null
        : ref.watch(catalogCategoriesProvider);
    final pageQuery = CatalogPageQuery(
      scope: CatalogPageScope.sellable,
      search: _query,
      categoryId: _categoryId,
      offset: _offset,
      limit: _pageSize,
    );
    final itemsState = _showSavedCarts
        ? null
        : ref.watch(catalogPageProvider(pageQuery));
    final categories = categoryState?.value ?? const <ProductCategory>[];
    final promotions =
        ref.watch(promotionRulesProvider).value ?? const <PromotionRule>[];
    final taxState = ref.watch(taxRulesProvider);
    final taxRules = taxState.value ?? const <TaxRule>[];

    return CallbackShortcuts(
      bindings: searchShortcutBindings(
        Localizations.localeOf(context),
        _focusSearch,
      ),
      child: Focus(
        autofocus: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final dockCart = constraints.maxWidth >= 920;
            return Scaffold(
              body: SafeArea(
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          constraints.maxWidth >= 1050 ? 32 : 18,
                          18,
                          constraints.maxWidth >= 1050 ? 32 : 18,
                          18,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _WorkspaceHeader(
                              storeName: widget.store.businessName,
                              cart: _cart,
                              showCartButton: !dockCart,
                              onShowCart: _cartBusy ? null : _showCart,
                              savedCartCount: _parkedCount,
                              savedCartsSelected: _showSavedCarts,
                              savedCartsBusy: _cartBusy,
                              scanBusy: _scans.busy,
                              onToggleSavedCarts: _toggleSavedCarts,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              l10n.pointOfSale,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.headlineSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.5,
                                  ),
                            ),
                            const SizedBox(height: 2),
                            if (openedAt != null &&
                                openedAt < _startedAt &&
                                _acknowledgedSession != openedAt)
                              _RecoveredCashNotice(
                                openedAt: openedAt,
                                onReview: widget.onOpenCash,
                                onContinue: () => setState(
                                  () => _acknowledgedSession = openedAt,
                                ),
                              )
                            else
                              Text(
                                l10n.posReady,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context).hintColor,
                                    ),
                              ),
                            const SizedBox(height: 12),
                            if (_showSavedCarts)
                              Expanded(
                                child: SavedCartsPanel(
                                  key: const Key('saved-carts-panel'),
                                  maxListHeight: double.infinity,
                                  drafts: _parkedDrafts,
                                  totalCount: _parkedCount,
                                  offset: _parkedOffset,
                                  pageSize: _parkedPageSize,
                                  onPageChanged: (offset) {
                                    if (!_cartBusy) {
                                      unawaited(
                                        _openSavedCarts(offset: offset),
                                      );
                                    }
                                  },
                                  canResume: _cart.value.isEmpty,
                                  busy: _cartBusy,
                                  onResume: _resumeSavedCart,
                                  onDiscard: _discardSavedCart,
                                  onClose: _closeSavedCarts,
                                ),
                              )
                            else ...[
                              TextField(
                                key: const Key('catalog-search'),
                                controller: _searchController,
                                focusNode: _searchFocus,
                                autofocus: true,
                                onChanged: _searchChanged,
                                onSubmitted: _searchSubmitted,
                                // A scanner's Enter must not relinquish focus.
                                onEditingComplete: () {},
                                textInputAction: TextInputAction.search,
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  hintText: l10n.searchProducts,
                                  suffixIcon: _searchController.text.isEmpty
                                      ? IconButton(
                                          tooltip: l10n.searchHint,
                                          onPressed: _focusSearch,
                                          icon: const Icon(
                                            Icons.info_outline_rounded,
                                          ),
                                        )
                                      : IconButton(
                                          tooltip: l10n.cancel,
                                          icon: const Icon(Icons.close_rounded),
                                          onPressed: () {
                                            _searchController.clear();
                                            _searchChanged('');
                                          },
                                        ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Text(
                                    l10n.catalog,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleLarge
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(width: 10),
                                  if (itemsState?.value
                                      case final CatalogPage page)
                                    _CountPill(count: page.total),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 255,
                                        ),
                                        child: OutlinedButton.icon(
                                          key: const Key('pos-category-filter'),
                                          onPressed: () =>
                                              _chooseCategory(categories),
                                          icon: const Icon(
                                            Icons.filter_list_rounded,
                                          ),
                                          label: Text(
                                            l10n.categoryFilterValue(
                                              categories
                                                      .where(
                                                        (category) =>
                                                            category.id ==
                                                            _categoryId,
                                                      )
                                                      .isEmpty
                                                  ? l10n.allCategories
                                                  : categories
                                                        .firstWhere(
                                                          (category) =>
                                                              category.id ==
                                                              _categoryId,
                                                        )
                                                        .name,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Expanded(
                                child: itemsState!.when(
                                  loading: () => const Center(
                                    child: CircularProgressIndicator(),
                                  ),
                                  error: (error, stackTrace) => _CatalogNotice(
                                    icon: Icons.error_outline_rounded,
                                    title: l10n.catalogLoadFailed,
                                    caption: l10n.retry,
                                    onAction: () => ref.invalidate(
                                      catalogPageProvider(pageQuery),
                                    ),
                                  ),
                                  data: (page) {
                                    if (page.items.isEmpty && _offset > 0) {
                                      WidgetsBinding.instance
                                          .addPostFrameCallback((_) {
                                            if (mounted &&
                                                _offset == pageQuery.offset) {
                                              setState(
                                                () => _offset = (page.total == 0
                                                    ? 0
                                                    : ((page.total - 1) ~/
                                                              _pageSize) *
                                                          _pageSize),
                                              );
                                            }
                                          });
                                    }
                                    if (page.total == 0) {
                                      // Check only one unfiltered row to distinguish
                                      // an empty store from a catalog of inactive items.
                                      final unfiltered =
                                          _query.isEmpty && _categoryId == null
                                          ? ref.watch(
                                              catalogPageProvider(
                                                const CatalogPageQuery(
                                                  scope: CatalogPageScope.live,
                                                  limit: 1,
                                                ),
                                              ),
                                            )
                                          : null;
                                      final hasUnsellableProducts =
                                          (unfiltered?.value?.total ?? 0) > 0;
                                      return _CatalogNotice(
                                        icon:
                                            _query.isEmpty &&
                                                _categoryId == null
                                            ? Icons.inventory_2_outlined
                                            : Icons.search_off_rounded,
                                        title: hasUnsellableProducts
                                            ? l10n.noSellableProducts
                                            : (_query.isEmpty &&
                                                      _categoryId == null
                                                  ? l10n.catalogEmptyTitle
                                                  : l10n.noSearchResults),
                                        caption: l10n.catalogEmptySubtitle,
                                        onAction:
                                            ref
                                                .read(commercialAccessProvider)
                                                .allows(
                                                  AccessAction.manageCatalog,
                                                )
                                            ? widget.onManageProducts
                                            : null,
                                        actionLabel: l10n.manageProducts,
                                      );
                                    }
                                    final names = {
                                      for (final category in categories)
                                        category.id: category.name,
                                    };
                                    return Column(
                                      children: [
                                        Expanded(
                                          child: LayoutBuilder(
                                            builder: (context, layout) =>
                                                GridView.builder(
                                                  key: const Key(
                                                    'catalog-product-grid',
                                                  ),
                                                  padding:
                                                      const EdgeInsets.only(
                                                        bottom: 18,
                                                      ),
                                                  itemCount: page.items.length,
                                                  gridDelegate:
                                                      SliverGridDelegateWithMaxCrossAxisExtent(
                                                        maxCrossAxisExtent:
                                                            layout.maxWidth <
                                                                480
                                                            ? 430
                                                            : 320,
                                                        mainAxisExtent:
                                                            PosProductCard.extent(
                                                              context,
                                                            ),
                                                        crossAxisSpacing: 14,
                                                        mainAxisSpacing: 14,
                                                      ),
                                                  itemBuilder:
                                                      (context, index) {
                                                        final item =
                                                            page.items[index];
                                                        return PosProductCard(
                                                          key: ValueKey(
                                                            item.id,
                                                          ),
                                                          item: item,
                                                          categoryName:
                                                              names[item
                                                                  .categoryId],
                                                          onAdd: _productAddBusy
                                                              ? null
                                                              : () =>
                                                                    _addToCart(
                                                                      item,
                                                                    ),
                                                        );
                                                      },
                                                ),
                                          ),
                                        ),
                                        CatalogPager(
                                          offset: _offset,
                                          limit: _pageSize,
                                          total: page.total,
                                          onPrevious: () => _movePage(-1),
                                          onNext: () => _movePage(1),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    if (dockCart)
                      SizedBox(
                        width: 334,
                        child: ValueListenableBuilder<String?>(
                          valueListenable: _couponCode,
                          builder: (context, code, child) => DraftCartPanel(
                            cart: _cart,
                            onQuantityChanged: _changeQuantity,
                            onLineEdit: _editCartLine,
                            onOrderDiscountEdit: _canProposeDiscount
                                ? _editOrderDiscount
                                : null,
                            onRemoveManualDiscounts:
                                !ref
                                        .read(commercialAccessProvider)
                                        .allows(AccessAction.manualDiscount) &&
                                    _activeDraft?.checkoutLocked != true
                                ? () => _updateDraft(
                                    (cart) => cart.withoutManualDiscounts(),
                                  )
                                : null,
                            onClear: _confirmClearCart,
                            showClose: false,
                            onSave: _openSaveCart,
                            busy: _cartBusy,
                            promotionRules: promotions,
                            taxRules: taxRules,
                            taxRulesReady:
                                taxState.value != null && !taxState.hasError,
                            couponCode: code,
                            onCouponApply: _applyCoupon,
                            onCouponClear: _removeCoupon,
                            onReprice: _repriceLine,
                            onCheckout: _checkoutOpen ? null : _openCheckout,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

final class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader({
    required this.storeName,
    required this.cart,
    required this.showCartButton,
    required this.onShowCart,
    required this.savedCartCount,
    required this.savedCartsSelected,
    required this.savedCartsBusy,
    required this.scanBusy,
    required this.onToggleSavedCarts,
  });

  final String storeName;
  final ValueNotifier<DraftCart> cart;
  final bool showCartButton;
  final VoidCallback? onShowCart;
  final int savedCartCount;
  final bool savedCartsSelected;
  final bool savedCartsBusy;
  final bool scanBusy;
  final VoidCallback onToggleSavedCarts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Scale the threshold with the text scaler so large fonts degrade to
        // the badged icon before the store name or actions clip.
        final compact =
            constraints.maxWidth <
            560 * MediaQuery.textScalerOf(context).scale(1);
        return Row(
          children: [
            Expanded(
              child: Text(
                storeName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (savedCartsBusy)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Tooltip(
                  message: scanBusy ? l10n.posScanProcessing : l10n.draftSaving,
                  child: const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
            SavedCartsButton(
              count: savedCartCount,
              selected: savedCartsSelected,
              busy: savedCartsBusy,
              compact: compact,
              onPressed: onToggleSavedCarts,
            ),
            if (showCartButton) ...[
              const SizedBox(width: 8),
              ValueListenableBuilder<DraftCart>(
                valueListenable: cart,
                builder: (context, value, child) => IconButton.outlined(
                  key: const Key('open-cart-sheet'),
                  tooltip: l10n.showCart,
                  onPressed: onShowCart,
                  icon: Badge.count(
                    count: value.unitCount,
                    isLabelVisible: value.unitCount > 0,
                    child: const Icon(Icons.shopping_cart_outlined),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}

final class _CountPill extends StatelessWidget {
  const _CountPill({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text('$count', style: const TextStyle(fontWeight: FontWeight.w600)),
  );
}

final class _CatalogNotice extends StatelessWidget {
  const _CatalogNotice({
    required this.icon,
    required this.title,
    required this.caption,
    this.onAction,
    this.actionLabel,
  });

  final IconData icon;
  final String title;
  final String caption;
  final VoidCallback? onAction;
  final String? actionLabel;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 78,
            height: 78,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(
              icon,
              size: 38,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 22),
          Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            caption,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          if (onAction != null) ...[
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: onAction,
              icon: const Icon(Icons.add),
              label: Text(actionLabel ?? caption),
            ),
          ],
        ],
      ),
    ),
  );
}

/// A recovered financial session is informational, not an automatic closing.
final class _RecoveredCashNotice extends StatelessWidget {
  const _RecoveredCashNotice({
    required this.openedAt,
    required this.onReview,
    required this.onContinue,
  });

  final int openedAt;
  final VoidCallback? onReview;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final local = DateTime.fromMillisecondsSinceEpoch(openedAt);
    final material = MaterialLocalizations.of(context);
    final date = material.formatShortDate(local);
    final time = material.formatTimeOfDay(TimeOfDay.fromDateTime(local));
    final theme = Theme.of(context);
    return Container(
      key: const Key('pos-recovered-cash'),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHigh,
        border: Border.all(color: colors.primary),
        borderRadius: BorderRadius.circular(12),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final info = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.info_outline_rounded, color: colors.primary, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.cashRecoveredTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.cashRecoveredNotice('$date · $time'),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          );
          final actions = Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              if (onReview != null)
                FilledButton.icon(
                  key: const Key('pos-recovered-cash-review'),
                  onPressed: onReview,
                  icon: const Icon(
                    Icons.account_balance_wallet_outlined,
                    size: 18,
                  ),
                  label: Text(l10n.cashRecoveredReview),
                ),
              TextButton(
                key: const Key('pos-recovered-cash-continue'),
                onPressed: onContinue,
                child: Text(l10n.cashRecoveredContinue),
              ),
            ],
          );
          if (constraints.maxWidth >= 760 &&
              MediaQuery.textScalerOf(context).scale(14) <= 18) {
            return Row(
              children: [
                Expanded(child: info),
                const SizedBox(width: 12),
                actions,
              ],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [info, const SizedBox(height: 8), actions],
          );
        },
      ),
    );
  }
}
