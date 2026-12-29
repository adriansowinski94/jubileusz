import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/supabase_providers.dart';
import '../../domain/cards.dart';
import '../../state/auth_providers.dart';
import '../../widgets/card_face.dart';
import '../../widgets/common.dart';
import '../../widgets/number_stepper.dart';

/// Talia kart specjalnych: podgląd, edycja i druk.
class CardsScreen extends ConsumerWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardsProvider);
    final isHost = ref.watch(isHostProvider);

    void edit(SpecialCard card) => showDialog<void>(
      context: context,
      builder: (context) => _CardDialog(card: card),
    );

    return AppPage(
      title: 'Karty specjalne',
      child: AsyncView(
        value: cards,
        onRetry: () => ref.invalidate(cardsProvider),
        builder: (all) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'W talii: ${CardDeck.build(all).length} kart. '
              'Jedna karta na gracza w grze.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textMuted),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                if (isHost)
                  FilledButton.icon(
                    onPressed: () => edit(
                      const SpecialCard(id: 0, name: '', description: ''),
                    ),
                    icon: const Icon(Icons.add),
                    label: const Text('DODAJ KARTĘ'),
                  ),
                OutlinedButton.icon(
                  onPressed: () => context.go('/karty/druk'),
                  icon: const Icon(Icons.print),
                  label: const Text('KARTKI DO DRUKU'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 16,
              runSpacing: 16,
              children: [
                for (final c in all)
                  Opacity(
                    opacity: c.active ? 1 : 0.35,
                    child: GestureDetector(
                      onTap: isHost ? () => edit(c) : null,
                      child: CardFace(card: c),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CardDialog extends ConsumerStatefulWidget {
  const _CardDialog({required this.card});

  final SpecialCard card;

  @override
  ConsumerState<_CardDialog> createState() => _CardDialogState();
}

class _CardDialogState extends ConsumerState<_CardDialog> {
  late final _name = TextEditingController(text: widget.card.name);
  late final _description = TextEditingController(
    text: widget.card.description,
  );
  late int _copies = widget.card.copies;
  late bool _active = widget.card.active;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    final description = _description.text.trim();
    if (name.isEmpty || description.isEmpty) {
      setState(() => _error = 'Wpisz nazwę i opis.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await guard(
      context,
      () => ref
          .read(cardRepositoryProvider)
          .saveCard(
            SpecialCard(
              id: widget.card.id,
              name: name,
              description: description,
              copies: _copies,
              active: _active,
            ),
          ),
      onError: (message) => setState(() => _error = message),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    ref.invalidate(cardsProvider);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    return AlertDialog(
      scrollable: true,
      title: Text(widget.card.id == 0 ? 'Nowa karta' : 'Karta'),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Nazwa',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              minLines: 2,
              maxLines: 5,
              decoration: const InputDecoration(
                labelText: 'Co robi',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
            ),
            if (widget.card.effect != null) ...[
              const SizedBox(height: 8),
              const Text(
                'Efekt tej karty wykonuje apka – opis go nie zmieni.',
                style: TextStyle(color: AppColors.textMuted),
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(child: Text('Sztuk w talii')),
                NumberStepper(
                  value: _copies,
                  min: 1,
                  max: 5,
                  onChanged: (v) => setState(() => _copies = v),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('W talii'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            if (error != null)
              Text(error, style: const TextStyle(color: Colors.redAccent)),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('ANULUJ'),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: const Text('ZAPISZ'),
        ),
      ],
    );
  }
}
