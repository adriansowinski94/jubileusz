import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/errors.dart';
import '../../data/supabase_providers.dart';
import '../../domain/cards.dart';
import '../../services/diploma_pdf.dart';
import '../../services/save_file.dart';
import '../../widgets/card_face.dart';
import '../../widgets/common.dart';

/// Kartki do wycięcia: strony A4 po 9 sztuk.
class CardsPrintScreen extends ConsumerWidget {
  const CardsPrintScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cards = ref.watch(cardsProvider);
    return AppPage(
      title: 'Kartki do druku',
      backTo: '/karty',
      maxWidth: 800,
      child: AsyncView(
        value: cards,
        onRetry: () => ref.invalidate(cardsProvider),
        builder: (all) => _Pages(
          cards: [
            for (final c in all)
              if (c.active)
                for (var i = 0; i < c.copies; i++) c,
          ],
        ),
      ),
    );
  }
}

class _Pages extends StatefulWidget {
  const _Pages({required this.cards});

  final List<SpecialCard> cards;

  @override
  State<_Pages> createState() => _PagesState();
}

class _PagesState extends State<_Pages> {
  static const _perPage = 9;

  bool _saving = false;
  late final List<GlobalKey> _keys = [
    for (var i = 0; i < widget.cards.length; i += _perPage) GlobalKey(),
  ];

  Future<void> _save() async {
    setState(() => _saving = true);
    var saved = false;
    final ok = await guard(context, () async {
      final pages = <Uint8List>[];
      for (final key in _keys) {
        final boundary = key.currentContext?.findRenderObject();
        if (boundary is! RenderRepaintBoundary) continue;
        final image = await boundary.toImage(pixelRatio: 2);
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        image.dispose();
        if (png != null) pages.add(png.buffer.asUint8List());
      }
      try {
        saved = await savePagesPdf(pages, 'karty.pdf');
      } catch (_) {
        throw const AppException(
          'Nie udało się zapisać pliku. Spróbuj w innym folderze.',
        );
      }
    });
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok && saved) showMessage(context, 'Kartki zapisane.');
  }

  @override
  Widget build(BuildContext context) {
    // Nie ListView: strony muszą być narysowane także poza ekranem.
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Text(
            'Wydrukuj, wytnij i losujcie zakryte. W kreatorze turnieju '
            'wybierz „Papierowe kartki”.',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          if (canSaveFiles)
            FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: const Icon(Icons.picture_as_pdf),
              label: Text(_saving ? 'ZAPISUJĘ…' : 'ZAPISZ PDF'),
            )
          else
            const Text('PDF zapiszesz na komputerze.'),
          const SizedBox(height: 16),
          for (final (page, key) in _keys.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: FittedBox(
                child: RepaintBoundary(
                  key: key,
                  child: Container(
                    width: 794,
                    height: 1122,
                    color: Colors.white,
                    alignment: Alignment.topCenter,
                    padding: const EdgeInsets.only(top: 33),
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 24,
                      children: [
                        for (final c
                            in widget.cards
                                .skip(page * _perPage)
                                .take(_perPage))
                          CardFace(card: c, printed: true),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
