class CalibrationMap {
  const CalibrationMap({
    required String name,
    required String rowAxisLabel,
    required String rowAxisUnit,
    required String columnAxisLabel,
    required String columnAxisUnit,
    required this.rowHeaders,
    required this.columnHeaders,
    required this.values,
  })  : _name = name,
        _rowAxisLabel = rowAxisLabel,
        _rowAxisUnit = rowAxisUnit,
        _columnAxisLabel = columnAxisLabel,
        _columnAxisUnit = columnAxisUnit;

  final String? _name;
  final String? _rowAxisLabel;
  final String? _rowAxisUnit;
  final String? _columnAxisLabel;
  final String? _columnAxisUnit;
  final List<double> rowHeaders;
  final List<double> columnHeaders;
  final List<List<double>> values;

  String get name => _name ?? 'Mapa';
  String get rowAxisLabel => _rowAxisLabel ?? 'MAP';
  String get rowAxisUnit => _rowAxisUnit ?? 'kPa';
  String get columnAxisLabel => _columnAxisLabel ?? 'RPM';
  String get columnAxisUnit => _columnAxisUnit ?? 'rpm';

  int get rowCount => values.length;
  int get columnCount => values.isEmpty ? 0 : values.first.length;

  CalibrationMap copyWith({
    String? name,
    String? rowAxisLabel,
    String? rowAxisUnit,
    String? columnAxisLabel,
    String? columnAxisUnit,
    List<double>? rowHeaders,
    List<double>? columnHeaders,
    List<List<double>>? values,
  }) {
    return CalibrationMap(
      name: name ?? this.name,
      rowAxisLabel: rowAxisLabel ?? this.rowAxisLabel,
      rowAxisUnit: rowAxisUnit ?? this.rowAxisUnit,
      columnAxisLabel: columnAxisLabel ?? this.columnAxisLabel,
      columnAxisUnit: columnAxisUnit ?? this.columnAxisUnit,
      rowHeaders: rowHeaders ?? this.rowHeaders,
      columnHeaders: columnHeaders ?? this.columnHeaders,
      values: values ?? this.values,
    );
  }

  CalibrationMap updateCell(int row, int column, double value) {
    final clone = values.map((line) => List<double>.from(line)).toList();
    clone[row][column] = value;
    return copyWith(values: clone);
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'rowAxisLabel': rowAxisLabel,
      'rowAxisUnit': rowAxisUnit,
      'columnAxisLabel': columnAxisLabel,
      'columnAxisUnit': columnAxisUnit,
      'rowHeaders': rowHeaders,
      'columnHeaders': columnHeaders,
      'values': values,
    };
  }

  factory CalibrationMap.fromJson(Map<String, dynamic> json) {
    return CalibrationMap(
      name: (json['name'] as String?) ?? 'Mapa',
      rowAxisLabel: (json['rowAxisLabel'] as String?) ?? 'MAP',
      rowAxisUnit: (json['rowAxisUnit'] as String?) ?? 'kPa',
      columnAxisLabel: (json['columnAxisLabel'] as String?) ?? 'RPM',
      columnAxisUnit: (json['columnAxisUnit'] as String?) ?? 'rpm',
      rowHeaders: _toDoubleList(json['rowHeaders']),
      columnHeaders: _toDoubleList(json['columnHeaders']),
      values: _toGrid(json['values']),
    );
  }

  static List<double> _toDoubleList(Object? raw) {
    if (raw is! List) return const [];
    return raw.whereType<num>().map((value) => value.toDouble()).toList();
  }

  static List<List<double>> _toGrid(Object? raw) {
    if (raw is! List) return const [];
    return raw
        .whereType<List>()
        .map(
          (row) => row.whereType<num>().map((value) => value.toDouble()).toList(),
        )
        .toList();
  }
}
