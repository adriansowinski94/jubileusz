import 'package:file_selector/file_selector.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../services/media_files.dart';
import '../state/media_provider.dart';
import '../state/settings_provider.dart';
import 'common.dart';

/// Okno wyboru folderu z mediami. Wybór zostaje na tym komputerze.
Future<void> pickMediaFolder(BuildContext context, WidgetRef ref) async {
  final settings = ref.read(settingsProvider);
  final folder = await getDirectoryPath(
    initialDirectory: ref.read(mediaLibraryProvider).value?.folder,
  );
  if (folder == null) return;
  final files = await scanMediaFolder(folder);
  if (!context.mounted) return;
  if (files.isEmpty) {
    showMessage(context, 'W tym folderze nie ma plików.');
    return;
  }
  ref
      .read(settingsProvider.notifier)
      .change(settings.copyWith(mediaFolder: folder));
  ref.invalidate(mediaLibraryProvider);
  showMessage(context, 'Media podłączone (${files.length} plików).');
}

/// Karta na stronie startowej, gdy komputer nie ma jeszcze mediów.
class MediaFolderCard extends ConsumerWidget {
  const MediaFolderCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final media = ref.watch(mediaLibraryProvider);
    if (!mediaSupported || media.isLoading || media.value != null) {
      return const SizedBox.shrink();
    }
    return SectionCard(
      child: Row(
        children: [
          const Icon(Icons.perm_media),
          const SizedBox(width: 12),
          const Expanded(
            child: Text(
              'Nie widzę folderu z filmami i muzyką. '
              'Wskaż go raz, apka go zapamięta.',
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            onPressed: () => pickMediaFolder(context, ref),
            child: const Text('WSKAŻ FOLDER'),
          ),
        ],
      ),
    );
  }
}
