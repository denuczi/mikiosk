import 'dart:convert';

import 'package:flutter/services.dart';

import '../domain/country_pack.dart';

final class BundledCountryPackLoader {
  const BundledCountryPackLoader();

  Future<CountryPack> loadGeneric() async {
    final contents = await rootBundle.loadString(
      'assets/country_packs/generic.v1.json',
    );
    final decoded = jsonDecode(contents);
    if (decoded is! Map<String, Object?>) {
      throw const FormatException('Country pack root must be an object');
    }
    return CountryPack.fromJson(decoded);
  }
}
