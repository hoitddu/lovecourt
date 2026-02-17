class OcrLine {
  const OcrLine({
    required this.text,
    required this.xMin,
    required this.xMax,
    required this.yMin,
    required this.yMax,
  });

  final String text;
  final int xMin;
  final int xMax;
  final int yMin;
  final int yMax;

  factory OcrLine.fromJson(Map<String, dynamic> json) {
    return OcrLine(
      text: (json['text'] as String?) ?? '',
      xMin: (json['xMin'] as num?)?.toInt() ?? 0,
      xMax: (json['xMax'] as num?)?.toInt() ?? 0,
      yMin: (json['yMin'] as num?)?.toInt() ?? 0,
      yMax: (json['yMax'] as num?)?.toInt() ?? 0,
    );
  }

  int get centerX => (xMin + xMax) ~/ 2;
  int get height => yMax - yMin;

  @override
  String toString() =>
      'OcrLine("$text", x:$xMin-$xMax, y:$yMin-$yMax)';
}
