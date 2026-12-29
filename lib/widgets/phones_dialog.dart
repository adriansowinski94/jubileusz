import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../core/config.dart';
import '../domain/pilot_protocol.dart';
import '../state/pilot_host.dart';
import '../state/settings_provider.dart';
import '../state/tournament_controller.dart';
import 'common.dart';
import 'qr_code.dart';

const _webUrlKey = 'web_url';

/// Okno „Telefony”: kod QR i lista połączonych graczy.
Future<void> showPhonesDialog(BuildContext context, WidgetRef ref) {
  ref.read(pilotWantedProvider.notifier).enable();
  return showDialog<void>(
    context: context,
    builder: (context) => const _PhonesDialog(),
  );
}

class _PhonesDialog extends ConsumerStatefulWidget {
  const _PhonesDialog();

  @override
  ConsumerState<_PhonesDialog> createState() => _PhonesDialogState();
}

class _PhonesDialogState extends ConsumerState<_PhonesDialog> {
  late String _webUrl =
      ref.read(settingsStoreProvider).text(_webUrlKey) ?? AppConfig.webUrl;

  Future<void> _editUrl() async {
    final field = TextEditingController(text: _webUrl);
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Adres wersji web'),
        content: TextField(
          controller: field,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('ANULUJ'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(field.text.trim()),
            child: const Text('ZAPISZ'),
          ),
        ],
      ),
    );
    if (url == null || !mounted) return;
    final value = url.startsWith('http') ? url : null;
    await ref.read(settingsStoreProvider).setText(_webUrlKey, value);
    if (mounted) setState(() => _webUrl = value ?? AppConfig.webUrl);
  }

  Future<void> _reset() async {
    final ok = await confirm(
      context,
      title: 'Odłączyć telefony?',
      message: 'Zmieni się kod. Trzeba będzie zeskanować go jeszcze raz.',
      action: 'ODŁĄCZ',
    );
    if (ok && mounted) ref.read(pilotHostProvider.notifier).reset();
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(pilotHostProvider);
    final tournament = ref.watch(tournamentProvider).value?.tournament;
    return AlertDialog(
      scrollable: true,
      title: const Text('Telefony', textAlign: TextAlign.center),
      content: SizedBox(
        width: 340,
        child: session == null
            ? const Text('Zaloguj się kontem turnieju, aby podłączyć telefony.')
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  QrCode(data: PilotCode.link(_webUrl, session.code)),
                  const SizedBox(height: 12),
                  const Text(
                    'Zeskanuj aparatem w telefonie i wybierz siebie.',
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  SelectableText(
                    session.code,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 6,
                      color: AppColors.gold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final player in [1, 2])
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Icon(
                            session.taken(player)
                                ? Icons.smartphone
                                : Icons.phonelink_off,
                            color: session.taken(player)
                                ? tournament?.colorOf(player)
                                : AppColors.textMuted,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              tournament?.nameOf(player) ?? 'Gracz $player',
                            ),
                          ),
                          Text(session.taken(player) ? 'połączony' : 'czeka'),
                        ],
                      ),
                    ),
                  TextButton.icon(
                    onPressed: _editUrl,
                    icon: const Icon(Icons.edit, size: 16),
                    label: Text(_webUrl, overflow: TextOverflow.ellipsis),
                  ),
                ],
              ),
      ),
      actions: [
        if (session != null && session.phones.isNotEmpty)
          TextButton(onPressed: _reset, child: const Text('ODŁĄCZ')),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ZAMKNIJ'),
        ),
      ],
    );
  }
}
