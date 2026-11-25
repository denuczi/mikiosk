import '../../l10n/generated/app_localizations.dart';
import '../domain/quantity.dart';

/// Localized selling-unit names. Persisted codes are never presentation labels.
String quantityUnitLabel(QuantityUnit unit, AppLocalizations l10n) =>
    switch (unit) {
      QuantityUnit.each => l10n.unitEach,
      QuantityUnit.kilogram => l10n.unitKilogram,
      QuantityUnit.liter => l10n.unitLiter,
      QuantityUnit.gram => l10n.unitGram,
      QuantityUnit.pound => l10n.unitPound,
      QuantityUnit.ounce => l10n.unitOunce,
      QuantityUnit.milliliter => l10n.unitMilliliter,
      QuantityUnit.usGallon => l10n.unitUsGallon,
      QuantityUnit.meter => l10n.unitMeter,
      QuantityUnit.centimeter => l10n.unitCentimeter,
    };
