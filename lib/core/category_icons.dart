import 'package:material_ui/material_ui.dart';

/// Ikony kategorii do wyboru (klucz = kolumna `categories.icon`).
const Map<String, IconData> categoryIcons = {
  'sports_soccer': Icons.sports_soccer,
  'sports_mma': Icons.sports_mma,
  'sports': Icons.sports,
  'sports_motorsports': Icons.sports_motorsports,
  'celebration': Icons.celebration,
  'sports_basketball': Icons.sports_basketball,
  'sports_tennis': Icons.sports_tennis,
  'sports_esports': Icons.sports_esports,
  'skateboarding': Icons.skateboarding,
  'downhill_skiing': Icons.downhill_skiing,
  'psychology': Icons.psychology,
  'extension': Icons.extension,
  'casino': Icons.casino,
  'gps_fixed': Icons.gps_fixed,
  'music_note': Icons.music_note,
  'star': Icons.star,
};

IconData categoryIcon(String? key) =>
    categoryIcons[key] ?? Icons.sports_esports;
