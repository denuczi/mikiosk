/// Per-device receipt preferences. Physical measurements are millimetres.
enum ReceiptPaper { thermal58, thermal80, a4, letter, custom }

enum ReceiptPrintMode { manual, automatic, historyOnly }

final class ReceiptPreferences {
  const ReceiptPreferences({
    this.paper = ReceiptPaper.thermal80,
    this.mode = ReceiptPrintMode.manual,
    this.printerUrl = '',
    this.width = 80,
    this.margin = 4,
    this.verticalMargin = 4,
    this.showLogo = true,
    this.showCustomer = false,
    this.showSaleCode = false,
  });

  final ReceiptPaper paper;
  final ReceiptPrintMode mode;
  final String printerUrl;
  final double width;
  final int margin, verticalMargin;
  final bool showLogo, showCustomer, showSaleCode;

  bool get roll => paper != ReceiptPaper.a4 && paper != ReceiptPaper.letter;
  double get paperWidth => switch (paper) {
    ReceiptPaper.thermal58 => 58,
    ReceiptPaper.thermal80 => 80,
    ReceiptPaper.a4 => 210,
    ReceiptPaper.letter => 215.9,
    ReceiptPaper.custom => width,
  };

  void validate() {
    if (!width.isFinite ||
        width < 48 ||
        width > 112 ||
        margin < 2 ||
        margin > 15 ||
        verticalMargin < 2 ||
        verticalMargin > 15 ||
        paperWidth - 2 * margin < 40 ||
        printerUrl.length > 2048 ||
        RegExp(r'[\x00-\x1f\x7f]').hasMatch(printerUrl)) {
      throw const FormatException('Invalid receipt preferences');
    }
  }

  ReceiptPreferences copyWith({
    ReceiptPaper? paper,
    ReceiptPrintMode? mode,
    String? printerUrl,
    double? width,
    int? margin,
    int? verticalMargin,
    bool? showLogo,
    bool? showCustomer,
    bool? showSaleCode,
  }) => ReceiptPreferences(
    paper: paper ?? this.paper,
    mode: mode ?? this.mode,
    printerUrl: printerUrl ?? this.printerUrl,
    width: width ?? this.width,
    margin: margin ?? this.margin,
    verticalMargin: verticalMargin ?? this.verticalMargin,
    showLogo: showLogo ?? this.showLogo,
    showCustomer: showCustomer ?? this.showCustomer,
    showSaleCode: showSaleCode ?? this.showSaleCode,
  );

  Map<String, Object> toJson() {
    validate();
    return {
      'paper': paper.name,
      'mode': mode.name,
      'printerUrl': printerUrl,
      'width': width,
      'margin': margin,
      'verticalMargin': verticalMargin,
      'showLogo': showLogo,
      'showCustomer': showCustomer,
      'showSaleCode': showSaleCode,
    };
  }

  factory ReceiptPreferences.fromJson(Object? raw) {
    if (raw is! Map<String, Object?>) {
      throw const FormatException('Invalid receipt preferences');
    }
    T read<T>(String key) {
      final value = raw[key];
      if (value is! T) throw FormatException('Invalid receipt field: $key');
      return value;
    }

    T option<T extends Enum>(String key, List<T> options) {
      final name = read<String>(key);
      for (final value in options) {
        if (value.name == name) return value;
      }
      throw FormatException('Invalid receipt field: $key');
    }

    final result = ReceiptPreferences(
      paper: option('paper', ReceiptPaper.values),
      mode: option('mode', ReceiptPrintMode.values),
      printerUrl: read<String>('printerUrl'),
      width: read<num>('width').toDouble(),
      margin: read<int>('margin'),
      verticalMargin: raw.containsKey('verticalMargin')
          ? read<int>('verticalMargin')
          : 4,
      showLogo: read<bool>('showLogo'),
      showCustomer: read<bool>('showCustomer'),
      showSaleCode: raw.containsKey('showSaleCode')
          ? read<bool>('showSaleCode')
          : false,
    );
    result.validate();
    return result;
  }

  @override
  bool operator ==(Object other) =>
      other is ReceiptPreferences &&
      paper == other.paper &&
      mode == other.mode &&
      printerUrl == other.printerUrl &&
      width == other.width &&
      margin == other.margin &&
      verticalMargin == other.verticalMargin &&
      showLogo == other.showLogo &&
      showCustomer == other.showCustomer &&
      showSaleCode == other.showSaleCode;

  @override
  int get hashCode => Object.hash(
    paper,
    mode,
    printerUrl,
    width,
    margin,
    verticalMargin,
    showLogo,
    showCustomer,
    showSaleCode,
  );
}
