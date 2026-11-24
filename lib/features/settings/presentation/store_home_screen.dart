import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/design/pos_theme.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../regional/domain/country_pack.dart';
import 'currency_name.dart';

/// First-run form for creating the single offline store profile.
final class StoreHomeScreen extends StatelessWidget {
  const StoreHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Container(
              margin: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(26),
              ),
              child: const SingleChildScrollView(
                padding: EdgeInsets.all(34),
                child: _CreateStoreForm(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

final class _CreateStoreForm extends ConsumerStatefulWidget {
  const _CreateStoreForm();

  @override
  ConsumerState<_CreateStoreForm> createState() => _CreateStoreFormState();
}

final class _CreateStoreFormState extends ConsumerState<_CreateStoreForm> {
  final _controller = TextEditingController();
  CountryPack? _selectedPack;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final strings = AppLocalizations.of(context)!;
    final pack = _selectedPack;
    if (_saving || pack == null) return;
    if (_controller.text.trim().isEmpty ||
        _controller.text.trim().length > 120) {
      setState(() => _error = strings.setupValidation);
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(initializeStoreProvider(pack)).call(_controller.text);
      if (!mounted) return;
      ref.invalidate(storeConfigurationProvider);
    } catch (_) {
      // Do not leak database paths or customer data into the visible UI.
      if (mounted) setState(() => _error = strings.setupFailure);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final packs = ref.watch(countryPackCatalogProvider).packs.toList()
      ..sort((a, b) => a.currency.code.compareTo(b.currency.code));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: PosPalette.selectionColor(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.shopping_basket_outlined,
                color: PosPalette.selectionInk(context),
              ),
            ),
            const SizedBox(width: 12),
            const Text(
              'Mikiosk',
              style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        const SizedBox(height: 35),
        Text(strings.phaseLabel, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 12),
        Text(
          strings.introTitle,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Text(strings.introCaption),
        const SizedBox(height: 28),
        TextField(
          controller: _controller,
          autofocus: true,
          maxLength: 120,
          enabled: !_saving,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (!_saving) _submit();
          },
          decoration: InputDecoration(
            border: const OutlineInputBorder(),
            labelText: strings.storeName,
            hintText: strings.storeNameHint,
            errorText: _error,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<CountryPack>(
          key: const Key('store-currency'),
          initialValue: _selectedPack,
          isExpanded: true,
          decoration: InputDecoration(labelText: strings.moneyCurrency),
          hint: Text(strings.selectStoreCurrency),
          items: [
            for (final pack in packs)
              DropdownMenuItem(
                value: pack,
                child: Text(
                  '${pack.currency.code} — ${currencyName(strings, pack.currency.code)}',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: _saving
              ? null
              : (pack) => setState(() => _selectedPack = pack),
        ),
        const SizedBox(height: 8),
        Text(
          strings.storeCurrencyNotice,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: _saving || _selectedPack == null ? null : _submit,
          child: _saving
              ? const SizedBox(
                  height: 18,
                  width: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(strings.createStore),
        ),
        const SizedBox(height: 30),
        Text(
          strings.ticketNotice,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
