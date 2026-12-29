import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../domain/media_names.dart';
import '../../domain/pilot_protocol.dart';
import '../../state/pilot_client.dart';
import '../../widgets/common.dart';

/// Soundboard w telefonie – dźwięk leci z głównego ekranu.
class PilotSounds extends ConsumerWidget {
  const PilotSounds({super.key, required this.files});

  final List<String> files;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (files.isEmpty) return const SizedBox.shrink();
    final client = ref.read(pilotClientProvider.notifier);
    return SectionCard(
      title: 'DŹWIĘKI',
      trailing: IconButton(
        icon: const Icon(Icons.stop_circle),
        tooltip: 'Stop',
        onPressed: () => client.send(PilotAction.stop),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
        children: [
          for (final (label, file) in soundboardSounds)
            if (files.contains(file))
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.all(18),
                ),
                onPressed: () => client.send(PilotAction.sound, value: file),
                child: Text(label),
              ),
        ],
      ),
    );
  }
}
