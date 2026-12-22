import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/media_names.dart';
import '../../state/media_provider.dart';
import '../../state/sound_player.dart';

/// Panel z dźwiękami. Pokazuje tylko te, których pliki istnieją.
Future<void> showSoundboard(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  builder: (context) => const _Soundboard(),
);

class _Soundboard extends ConsumerWidget {
  const _Soundboard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final library = ref.watch(mediaLibraryProvider).value;
    final sound = ref.watch(soundPlayerProvider);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Wrap(
          alignment: WrapAlignment.center,
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (label, file) in soundboardSounds)
              if (library?.path(file) != null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.all(20),
                  ),
                  onPressed: () => sound.effect([file]),
                  child: Text(label),
                ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.all(20),
              ),
              onPressed: sound.stopEffect,
              icon: const Icon(Icons.stop),
              label: const Text('STOP'),
            ),
          ],
        ),
      ),
    );
  }
}
