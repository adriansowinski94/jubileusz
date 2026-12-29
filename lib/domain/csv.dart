/// Tabela CSV, którą polski Excel otwiera od razu w kolumnach
/// (średniki, znacznik UTF-8 na początku).
String buildCsv(List<List<Object?>> rows) {
  final buffer = StringBuffer('\uFEFF');
  for (final row in rows) {
    buffer
      ..write(row.map(_cell).join(';'))
      ..write('\r\n');
  }
  return buffer.toString();
}

String _cell(Object? value) {
  final text = switch (value) {
    null => '',
    double() => value.toStringAsFixed(2).replaceAll('.', ','),
    _ => '$value',
  };
  return text.contains(RegExp('[;"\r\n]'))
      ? '"${text.replaceAll('"', '""')}"'
      : text;
}
