import 'dart:typed_data';

/// A commercial document, not an accounting engine. All amounts are already
/// formatted from immutable ledger values before crossing the render isolate.
final class ReceiptBlock {
  const ReceiptBlock(
    this.text, {
    this.strong = false,
    this.large = false,
    this.small = false,
    this.center = false,
    this.right = false,
    this.amount,
    this.qr = false,
    this.rule = false,
  });
  final String text;
  final bool strong, large, small, center, right, qr, rule;
  final String? amount;
}

final class ReceiptDocument {
  ReceiptDocument({
    required this.title,
    required Iterable<ReceiptBlock> blocks,
    required this.characterNote,
    this.logo,
  }) : blocks = List.unmodifiable(blocks);
  final String title, characterNote;
  final List<ReceiptBlock> blocks;
  final Uint8List? logo;
}
