import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/widgets/owner_approval_dialog.dart';
import '../../../app/providers.dart';
import '../../../app/documents/receipt_actions.dart';
import '../../../app/widgets/cash_access_notice.dart';
import '../../../core/presentation/money_display.dart';
import '../../../core/domain/quantity.dart';
import '../../../app/widgets/category_picker_dialog.dart';
import '../../../app/widgets/search_shortcuts.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../catalog/domain/catalog_models.dart';
import '../../access/domain/access_policy.dart';
import '../../promotions/domain/promotion_rule.dart';
import '../../settings/domain/store_configuration.dart';
import '../domain/draft_cart.dart';
import '../domain/price_calculation.dart';
import '../domain/saved_draft.dart';
import '../domain/sales_repository.dart';
import '../domain/sale_receipt_code.dart';
import 'widgets/checkout_dialog.dart';
import 'coupon_dialog.dart';
import 'pos_scan_queue.dart';
import 'cart_adjustment_dialogs.dart';
import 'widgets/measured_quantity_dialog.dart';
import 'widgets/save_cart_dialog.dart';
import 'widgets/pos_workspace_widgets.dart';
import 'widgets/pos_catalog_pane.dart';
import 'widgets/pos_cart_view.dart';
import 'pos_write_queue.dart';
import 'pos_draft_state.dart';
import 'pos_search_state.dart';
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
    this.onResumeReturn,
    super.key,
  });

  final StoreConfiguration store;
  final VoidCallback onManageProducts;
  final bool active;
  final VoidCallback? onOpenCash, onOpenHistory;
  final ValueChanged<String>? onResumeReturn;

  @override
  ConsumerState<PosWorkspaceScreen> createState() => PosWorkspaceScreenState();
}

final class PosWorkspaceScreenState extends ConsumerState<PosWorkspaceScreen> {
  final _searchController = TextEditingController();
  final _searchFocus = FocusNode();
  late final PosDraftState _draft;
  ValueNotifier<DraftCart> get _cart => _draft.cart;
  ValueNotifier<String?> get _couponCode => _draft.couponCode;
  SavedDraft? get _activeDraft => _draft.active;
  final _searchState = PosSearchState();
  String _query = '';
  String? _categoryId;
  static const int _pageSize = 60;
  int _offset = 0;
  // The compact cart is a separate route, not rebuilt by this screen's setState.
  final ValueNotifier<bool> _busyNotifier = ValueNotifier(false);
  List<SavedDraft> _parkedDrafts = const [];
  int _parkedCount = 0;
  int _parkedOffset = 0;
  static const int _parkedPageSize = 30;
  bool _parkedLoading = false;
  final _scans = PosScanQueue();

  int _draftLoadRevision = 0;
  bool _quantityDialogOpen = false;
  final _writeQueue = PosWriteQueue();
  bool _draftReady = false;
  bool _draftLoading = true;
  bool get _draftSaving => _writeQueue.busy;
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

  @override
  void initState() {
    super.initState();
    _startedAt = ref.read(applicationStartedAtProvider);
    _draft = PosDraftState(ref.read(countryPackProvider).currency);
    unawaited(_loadDrafts());
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusSearch());
  }

  /// Currency maintenance must not race queued POS writes. The database
  /// revalidates persisted drafts and pending checkout again at confirmation.
  Future<bool> readyForCurrencyChange() async {
    if (_scans.busy || _quantityDialogOpen || _parkedLoading) return false;
    await _writeQueue.settled;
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
    await _writeQueue.settled;
    return mounted &&
        !_draftSaving &&
        (allowPendingCheckout ||
            (!_checkoutOpen &&
                !_scans.busy &&
                !_parkedLoading &&
                !_quantityDialogOpen));
  }

  Future<void> _loadDrafts() async {
    final revision = ++_draftLoadRevision;
    if (!mounted) return;
    setState(() {
      _draftLoading = true;
      _draftReady = false;
    });
    try {
      final repository = ref.read(draftRepositoryProvider);
      final currency = ref.read(countryPackProvider).currency;
      final active = await repository.loadActive(widget.store.id, currency);
      final parkedCount = await repository.countParked(widget.store.id);
      if (!mounted || revision != _draftLoadRevision) return;
      _parkedCount = parkedCount;
      _parkedOffset = 0;
      _parkedDrafts = const [];
      _showSavedCarts = false;
      _draft.replace(active, currency);
      setState(() {
        _draftReady = true;
        _draftLoading = false;
      });
    } on Object {
      if (mounted && revision == _draftLoadRevision) {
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
    final result = _writeQueue.submit(
      operation,
      canStart: () =>
          mounted && _draftReady && _activeDraft?.checkoutLocked != true,
      onError: () {
        if (mounted) _showDraftError();
      },
      onBusyChanged: () => _operationStateChanged(() {}),
    );
    if (result == null) {
      _showScanMessage(AppLocalizations.of(context)!.posQueueFull);
      return Future.value(false);
    }
    return result;
  }

  Future<void> _persistDraft(DraftCart cart, String? couponCode) async {
    await _draft.persist(
      ref.read(draftRepositoryProvider),
      widget.store.id,
      cart,
      couponCode,
    );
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
      await _draft.park(ref.read(draftRepositoryProvider), trimmed);
      if (!mounted) return;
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
      final page = await loadParkedDraftPage(
        ref.read(draftRepositoryProvider),
        widget.store.id,
        _cart.value.currency,
        offset: offset,
        limit: _parkedPageSize,
      );
      if (!mounted) return;
      setState(() {
        _parkedDrafts = page.items;
        _parkedCount = page.total;
        _parkedOffset = page.offset;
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
      await _draft.resume(ref.read(draftRepositoryProvider), draft);
      if (!mounted) return;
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
    _searchState.dispose();
    _writeQueue.dispose();
    _scans.dispose();
    _searchController.dispose();
    _searchFocus.dispose();
    _draft.dispose();
    _busyNotifier.dispose();
    super.dispose();
  }

  void _searchChanged(String text) {
    _searchState.schedule(text, (query) {
      if (mounted) {
        setState(() {
          _query = query;
          _offset = 0;
        });
      }
    });
  }

  Future<void> _searchSubmitted(String text) async {
    final code = text.trim();
    final revision = _searchState.beginSubmission();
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
    _operationStateChanged(() {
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
      } else if (_searchState.revision == revision &&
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
        if (_searchState.revision == revision &&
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
    final searchRevision = _searchState.revision;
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
        if (mounted && _searchState.revision == searchRevision) _focusSearch();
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
      await _writeQueue.settled;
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

  Widget _cartView({
    required bool showClose,
    required VoidCallback onCheckout,
  }) => PosCartView(
    cart: _cart,
    couponCode: _couponCode,
    busy: _busyNotifier,
    showClose: showClose,
    onQuantityChanged: _changeQuantity,
    onLineEdit: _editCartLine,
    onOrderDiscountEdit: _canProposeDiscount ? _editOrderDiscount : null,
    canRemoveManualDiscounts: () => _activeDraft?.checkoutLocked != true,
    onRemoveManualDiscounts: () =>
        _updateDraft((cart) => cart.withoutManualDiscounts()),
    onClear: _confirmClearCart,
    onSave: _openSaveCart,
    onCouponApply: _applyCoupon,
    onCouponClear: _removeCoupon,
    onReprice: _repriceLine,
    onCheckout: onCheckout,
  );

  void _showCart() {
    if (_cartBusy) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 470),
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.84,
          child: Builder(
            builder: (sheetContext) => _cartView(
              showClose: true,
              onCheckout: () {
                Navigator.of(sheetContext).pop();
                unawaited(_openCheckout());
              },
            ),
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
      return CashAccessNotice(
        title: l10n.checkoutRecovery,
        description: l10n.checkoutRecoveryHint,
        icon: Icons.receipt_long_outlined,
        actionLabel: l10n.checkoutResume,
        actionKey: const Key('checkout-recover'),
        onAction: _checkoutOpen ? null : _openCheckout,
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
        description: widget.onResumeReturn == null
            ? l10n.returnPendingOther
            : l10n.returnRecoveryDirect,
        actionLabel: widget.onResumeReturn == null
            ? l10n.salesHistoryTitle
            : l10n.returnResume,
        icon: Icons.history,
        onAction: widget.onResumeReturn == null
            ? widget.onOpenHistory
            : () => widget.onResumeReturn!(access.pendingReturnSaleId!),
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
    final pageQuery = CatalogPageQuery(
      scope: CatalogPageScope.sellable,
      search: _query,
      categoryId: _categoryId,
      offset: _offset,
      limit: _pageSize,
    );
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
                            PosWorkspaceHeader(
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
                              PosRecoveredCashNotice(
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
                              Expanded(
                                child: PosCatalogPane(
                                  query: pageQuery,
                                  addBusy: _productAddBusy,
                                  onAdd: _addToCart,
                                  onChooseCategory: _chooseCategory,
                                  onManageProducts: widget.onManageProducts,
                                  onPageChanged: (offset) {
                                    if (mounted &&
                                        widget.active &&
                                        !_showSavedCarts &&
                                        _query == pageQuery.search &&
                                        _categoryId == pageQuery.categoryId &&
                                        _offset == pageQuery.offset) {
                                      setState(() => _offset = offset);
                                    }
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
                        child: _cartView(
                          showClose: false,
                          onCheckout: _openCheckout,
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
