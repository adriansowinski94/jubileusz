import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/supabase_providers.dart';
import '../../domain/media_names.dart';
import '../../services/media_files.dart';
import '../../services/settings_store.dart';
import '../../state/media_provider.dart';
import '../../state/settings_provider.dart';
import '../../state/sound_player.dart';
import '../../widgets/common.dart';
import '../../widgets/media_folder.dart';

/// Ustawienia tego urządzenia: media, głośność, tryb TV.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final tv = ref.watch(tvModeProvider);
    void change(AppSettings value) =>
        ref.read(settingsProvider.notifier).change(value);

    return AppPage(
      title: 'Ustawienia',
      maxWidth: 720,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            title: 'TRYB TV',
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: tv,
              title: const Text('Większe napisy i pełny ekran'),
              subtitle: Text(
                mediaSupported
                    ? 'Skrót: F11. Ekran nie gaśnie.'
                    : 'W przeglądarce pełny ekran włączasz sam (F11).',
              ),
              onChanged: (_) => ref.read(tvModeProvider.notifier).toggle(),
            ),
          ),
          if (mediaSupported) ...[
            const _MediaCard(),
            SectionCard(
              title: 'GŁOŚNOŚĆ',
              child: Column(
                children: [
                  _Volume(
                    label: 'Podkład gry',
                    value: settings.musicVolume,
                    onChanged: (v) => change(settings.copyWith(musicVolume: v)),
                  ),
                  _Volume(
                    label: 'Dźwięki',
                    value: settings.soundVolume,
                    onChanged: (v) => change(settings.copyWith(soundVolume: v)),
                    onTest: () =>
                        ref.read(soundPlayerProvider).effect(Sfx.result),
                  ),
                  _Volume(
                    label: 'Filmy',
                    value: settings.videoVolume,
                    onChanged: (v) => change(settings.copyWith(videoVolume: v)),
                  ),
                ],
              ),
            ),
            SectionCard(
              title: 'FILMY',
              child: Column(
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: settings.autoIntro,
                    title: const Text('Intro przed następną grą'),
                    onChanged: (v) => change(settings.copyWith(autoIntro: v)),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    value: settings.aiClips,
                    title: const Text('Filmy AI pomiędzy grami'),
                    onChanged: (v) => change(settings.copyWith(aiClips: v)),
                  ),
                ],
              ),
            ),
          ] else
            const SectionCard(
              title: 'MEDIA',
              child: Text(
                'Filmy, muzyka i soundboard działają w wersji Windows.',
              ),
            ),
        ],
      ),
    );
  }
}

class _MediaCard extends ConsumerWidget {
  const _MediaCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(mediaLibraryProvider).value;
    final games = ref.watch(gamesProvider).value ?? const [];
    final missing = [
      if (library != null)
        for (final g in games)
          if (g.active && library.missing(g.media).isNotEmpty)
            '${g.id}. ${g.shortName}: ${library.missing(g.media).join(', ')}',
    ];
    return SectionCard(
      title: 'FOLDER Z MEDIAMI',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            library == null
                ? 'Nie wybrano. Apka działa bez filmów i dźwięku.'
                : '${library.folder}\nPlików: ${library.count}',
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: () => pickMediaFolder(context, ref),
                icon: const Icon(Icons.folder_open),
                label: const Text('WSKAŻ FOLDER'),
              ),
              if (library != null)
                OutlinedButton.icon(
                  onPressed: () => ref.invalidate(mediaLibraryProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('SPRAWDŹ PONOWNIE'),
                ),
            ],
          ),
          if (library != null) ...[
            const SizedBox(height: 12),
            Text(
              missing.isEmpty
                  ? 'Wszystkie gry z puli mają komplet plików.'
                  : 'Brakuje:\n${missing.join('\n')}',
              style: TextStyle(
                color: missing.isEmpty
                    ? AppColors.textMuted
                    : Colors.orangeAccent,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Volume extends StatelessWidget {
  const _Volume({
    required this.label,
    required this.value,
    required this.onChanged,
    this.onTest,
  });

  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final VoidCallback? onTest;

  @override
  Widget build(BuildContext context) {
    final test = onTest;
    return Row(
      children: [
        SizedBox(width: 104, child: Text(label)),
        Expanded(
          child: Slider(value: value, divisions: 20, onChanged: onChanged),
        ),
        SizedBox(width: 48, child: Text('${(value * 100).round()}%')),
        if (test != null)
          IconButton(
            icon: const Icon(Icons.volume_up),
            tooltip: 'Sprawdź',
            onPressed: test,
          ),
      ],
    );
  }
}
