import 'package:drift/drift.dart';

/// Optional commercial details extend the existing single store identity.
/// The logo is a bounded PNG BLOB so a SQLite backup contains the profile.
Future<void> createStoreProfileDetails(GeneratedDatabase database) async {
  await database.customStatement('''
CREATE TABLE store_profile_details (
 store_id TEXT NOT NULL PRIMARY KEY REFERENCES store_profiles(id) ON DELETE RESTRICT,
 legal_name TEXT NOT NULL DEFAULT '' CHECK(length(legal_name) <= 160),
 tax_id TEXT NOT NULL DEFAULT '' CHECK(length(tax_id) <= 80),
 phone TEXT NOT NULL DEFAULT '' CHECK(length(phone) <= 64),
 email TEXT NOT NULL DEFAULT '' CHECK(length(email) <= 254),
 website TEXT NOT NULL DEFAULT '' CHECK(length(website) <= 250),
 address TEXT NOT NULL DEFAULT '' CHECK(length(address) <= 240),
 city TEXT NOT NULL DEFAULT '' CHECK(length(city) <= 120),
 region TEXT NOT NULL DEFAULT '' CHECK(length(region) <= 120),
 postal_code TEXT NOT NULL DEFAULT '' CHECK(length(postal_code) <= 32),
 country TEXT NOT NULL DEFAULT '' CHECK(length(country) <= 120),
 receipt_footer TEXT NOT NULL DEFAULT '' CHECK(length(receipt_footer) <= 400),
 logo_png BLOB CHECK(logo_png IS NULL OR
   (typeof(logo_png) = 'blob' AND length(logo_png) BETWEEN 33 AND 2097152))
)
''');
}
