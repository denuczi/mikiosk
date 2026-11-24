import 'package:material_ui/material_ui.dart';

import '../../../core/presentation/currency_name.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/store_profile.dart';

final class StoreProfileEditor extends StatefulWidget {
  const StoreProfileEditor({
    required this.profile,
    required this.repository,
    required this.pickLogo,
    required this.onSaved,
    super.key,
  });

  final StoreBusinessProfile profile;
  final StoreProfileRepository repository;
  final StoreLogoPicker pickLogo;
  final VoidCallback onSaved;

  @override
  State<StoreProfileEditor> createState() => _StoreProfileEditorState();
}

final class _StoreProfileEditorState extends State<StoreProfileEditor> {
  final _form = GlobalKey<FormState>();
  late StoreBusinessProfile _original = widget.profile;
  late final _controllers = {
    for (final field in StoreProfileField.values)
      field: TextEditingController(text: _original.details[field]),
  };
  final _fieldKeys = {
    for (final field in StoreProfileField.values) field: GlobalKey(),
  };
  late var _logo = _original.details.logo;
  bool _saving = false;
  bool _picking = false;
  bool _conflict = false;
  bool _confirming = false;
  bool _dirty = false;
  bool _saved = false;
  String? _error;

  bool get _busy => _saving || _picking;

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _changed() {
    final dirty =
        !identical(_logo, _original.details.logo) ||
        StoreProfileField.values.any(
          (field) =>
              field.normalize(_controllers[field]!.text) !=
              _original.details[field],
        );
    if (_dirty != dirty) {
      setState(() {
        _dirty = dirty;
        _saved = false;
      });
    }
  }

  Future<void> _selectLogo() async {
    if (_busy || _conflict) return;
    setState(() => _picking = true);
    try {
      final bytes = await widget.pickLogo();
      if (!mounted || bytes == null) return;
      if (!StoreLogoPolicy.accepts(bytes)) {
        throw const FormatException('Invalid logo');
      }
      setState(() {
        _logo = bytes;
        _error = null;
      });
      _changed();
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = AppLocalizations.of(context)!.storeProfileLogoFailed,
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _removeLogo() {
    setState(() => _logo = null);
    _changed();
  }

  Future<void> _save() async {
    if (_busy || !_dirty || _conflict) return;
    if (!_form.currentState!.validate()) {
      final field = StoreProfileField.values.firstWhere(
        (field) => field.validate(_controllers[field]!.text) != null,
      );
      final fieldContext = _fieldKeys[field]!.currentContext;
      if (fieldContext != null) {
        await Scrollable.ensureVisible(
          fieldContext,
          duration: const Duration(milliseconds: 180),
        );
      }
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _saving = true;
      _saved = false;
      _error = null;
    });
    try {
      final input = StoreProfileInput({
        for (final field in StoreProfileField.values)
          field: _controllers[field]!.text,
      }, logo: _logo);
      final saved = await widget.repository.save(_original, input);
      if (!mounted) return;
      setState(() {
        _original = saved;
        _logo = saved.details.logo;
        for (final field in StoreProfileField.values) {
          _controllers[field]!.text = saved.details[field];
        }
        _dirty = false;
        _saved = true;
      });
      widget.onSaved();
    } on StoreProfileConflict {
      if (mounted) {
        setState(() {
          _conflict = true;
          _error = l10n.storeProfileConflict;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = l10n.storeProfileSaveFailed);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _requestLeave() async {
    if (_busy || _confirming) return;
    if (!_dirty) {
      Navigator.of(context).pop();
      return;
    }
    final l10n = AppLocalizations.of(context)!;
    _confirming = true;
    try {
      final discard = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.storeProfileDiscardTitle),
          content: Text(l10n.storeProfileDiscardMessage),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.storeProfileDiscard),
            ),
          ],
        ),
      );
      if (mounted && discard == true) Navigator.of(context).pop();
    } finally {
      _confirming = false;
    }
  }

  String _label(AppLocalizations l10n, StoreProfileField field) =>
      switch (field) {
        StoreProfileField.businessName => l10n.storeName,
        StoreProfileField.legalName => l10n.storeProfileLegalName,
        StoreProfileField.taxId => l10n.storeProfileTaxId,
        StoreProfileField.phone => l10n.storeProfilePhone,
        StoreProfileField.email => l10n.storeProfileEmail,
        StoreProfileField.website => l10n.storeProfileWebsite,
        StoreProfileField.address => l10n.storeProfileAddress,
        StoreProfileField.city => l10n.storeProfileCity,
        StoreProfileField.region => l10n.storeProfileRegion,
        StoreProfileField.postalCode => l10n.storeProfilePostalCode,
        StoreProfileField.country => l10n.storeProfileCountry,
        StoreProfileField.receiptFooter => l10n.storeProfileReceiptFooter,
      };

  String? _validate(
    AppLocalizations l10n,
    StoreProfileField field,
    String? raw,
  ) => switch (field.validate(raw ?? '')) {
    null => null,
    StoreProfileValidation.required => l10n.storeProfileRequired,
    StoreProfileValidation.tooLong => l10n.storeProfileTooLong(field.maxLength),
    StoreProfileValidation.invalid => l10n.storeProfileInvalid,
    StoreProfileValidation.invalidEmail => l10n.storeProfileInvalidEmail,
    StoreProfileValidation.invalidWebsite => l10n.storeProfileInvalidWebsite,
  };

  Widget _field(AppLocalizations l10n, StoreProfileField field) {
    final footer = field == StoreProfileField.receiptFooter;
    return Padding(
      key: _fieldKeys[field],
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        key: Key('store-profile-${field.name}'),
        controller: _controllers[field],
        enabled: !_busy && !_conflict,
        onChanged: (_) => _changed(),
        validator: (value) => _validate(l10n, field, value),
        autovalidateMode: AutovalidateMode.onUserInteraction,
        keyboardType: switch (field) {
          StoreProfileField.email => TextInputType.emailAddress,
          StoreProfileField.phone => TextInputType.phone,
          StoreProfileField.website => TextInputType.url,
          StoreProfileField.receiptFooter => TextInputType.multiline,
          _ => TextInputType.text,
        },
        textInputAction: footer
            ? TextInputAction.newline
            : TextInputAction.next,
        minLines: footer ? 3 : 1,
        maxLines: footer ? 5 : 1,
        decoration: InputDecoration(
          labelText: _label(l10n, field),
          helperText: field == StoreProfileField.website ? 'https://…' : null,
          errorMaxLines: 3,
        ),
      ),
    );
  }

  Widget _logoEditor(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final logo = _logo;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Container(
                width: 84,
                height: 84,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: logo == null
                    ? Icon(
                        Icons.storefront_outlined,
                        size: 34,
                        color: theme.colorScheme.onSurfaceVariant,
                      )
                    : Image.memory(
                        logo,
                        fit: BoxFit.contain,
                        semanticLabel: l10n.storeProfileLogo,
                        errorBuilder: (context, error, stack) =>
                            const Icon(Icons.broken_image_outlined),
                      ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.storeProfileLogo,
                    style: theme.textTheme.titleSmall,
                  ),
                  OutlinedButton(
                    key: const Key('store-profile-logo-pick'),
                    onPressed: _busy || _conflict ? null : _selectLogo,
                    child: Text(
                      logo == null
                          ? l10n.storeProfileLogoChoose
                          : l10n.storeProfileLogoReplace,
                    ),
                  ),
                  if (logo != null)
                    TextButton(
                      onPressed: _busy || _conflict ? null : _removeLogo,
                      child: Text(l10n.storeProfileLogoRemove),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.storeProfileLogoHint,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final identity = _ProfileSection(
      title: l10n.storeProfileIdentity,
      children: [
        _logoEditor(l10n),
        _field(l10n, StoreProfileField.businessName),
        _field(l10n, StoreProfileField.legalName),
        _field(l10n, StoreProfileField.taxId),
      ],
    );
    final contact = _ProfileSection(
      title: l10n.storeProfileContact,
      children: [
        _field(l10n, StoreProfileField.phone),
        _field(l10n, StoreProfileField.email),
        _field(l10n, StoreProfileField.website),
      ],
    );
    final location = _ProfileSection(
      title: l10n.storeProfileLocation,
      children: [
        _field(l10n, StoreProfileField.address),
        _field(l10n, StoreProfileField.city),
        _field(l10n, StoreProfileField.region),
        _field(l10n, StoreProfileField.postalCode),
        _field(l10n, StoreProfileField.country),
      ],
    );
    final receipts = _ProfileSection(
      title: l10n.storeProfileReceipts,
      children: [
        _field(l10n, StoreProfileField.receiptFooter),
        Text(l10n.storeProfileReceiptHint, style: theme.textTheme.bodySmall),
        const Divider(height: 28),
        Text(l10n.moneyCurrency, style: theme.textTheme.labelLarge),
        const SizedBox(height: 4),
        Text(
          '${_original.currencyCode} · ${currencyName(l10n, _original.currencyCode)}',
        ),
        const SizedBox(height: 6),
        Text(l10n.storeProfileCurrencyHint, style: theme.textTheme.bodySmall),
      ],
    );
    return PopScope<void>(
      canPop: !_busy && !_dirty,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _requestLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            key: const Key('store-profile-back'),
            tooltip: l10n.close,
            onPressed: _busy ? null : _requestLeave,
            icon: const Icon(Icons.arrow_back),
          ),
          title: Text(l10n.storeProfileTitle),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final wide =
                        constraints.maxWidth >= 940 &&
                        MediaQuery.textScalerOf(context).scale(1) <= 1.3;
                    return SingleChildScrollView(
                      key: const Key('store-profile-scroll'),
                      padding: EdgeInsets.symmetric(
                        horizontal: wide ? 32 : 16,
                        vertical: 24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1000),
                          child: Form(
                            key: _form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l10n.storeProfileDescription,
                                  style: theme.textTheme.bodyLarge,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  l10n.storeProfileOptionalHint,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 24),
                                if (wide)
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Column(
                                          children: [
                                            identity,
                                            const SizedBox(height: 16),
                                            contact,
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 20),
                                      Expanded(
                                        child: Column(
                                          children: [
                                            location,
                                            const SizedBox(height: 16),
                                            receipts,
                                          ],
                                        ),
                                      ),
                                    ],
                                  )
                                else ...[
                                  identity,
                                  const SizedBox(height: 16),
                                  contact,
                                  const SizedBox(height: 16),
                                  location,
                                  const SizedBox(height: 16),
                                  receipts,
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1000),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_error != null) ...[
                          Text(
                            _error!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        Align(
                          alignment: Alignment.centerRight,
                          child: Wrap(
                            alignment: WrapAlignment.end,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              if (_dirty)
                                Text(
                                  l10n.storeProfileUnsaved,
                                  style: theme.textTheme.bodySmall,
                                )
                              else if (_saved && _error == null)
                                Text(
                                  l10n.storeProfileSaved,
                                  style: theme.textTheme.bodySmall,
                                ),
                              TextButton(
                                onPressed: _busy ? null : _requestLeave,
                                child: Text(l10n.close),
                              ),
                              FilledButton(
                                key: const Key('store-profile-save'),
                                onPressed: !_dirty || _busy || _conflict
                                    ? null
                                    : _save,
                                child: Text(
                                  _saving
                                      ? l10n.storeProfileSaving
                                      : l10n.saveProductChanges,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final class _ProfileSection extends StatelessWidget {
  const _ProfileSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            ...children,
          ],
        ),
      ),
    );
  }
}
