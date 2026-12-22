import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/category_icons.dart';
import '../../data/models.dart';
import '../../data/supabase_providers.dart';
import '../../widgets/common.dart';

/// Dodawanie i edycja kategorii (id = 0: nowa).
class CategoryDialog extends ConsumerStatefulWidget {
  const CategoryDialog({super.key, required this.category});

  final GameCategory category;

  @override
  ConsumerState<CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends ConsumerState<CategoryDialog> {
  late final _name = TextEditingController(text: widget.category.name);
  late String _icon = widget.category.icon ?? categoryIcons.keys.first;
  bool _busy = false;
  String? _error;

  bool get _isNew => widget.category.id == 0;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await guard(
      context,
      action,
      onError: (message) => setState(() => _error = message),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    ref
      ..invalidate(categoriesProvider)
      ..invalidate(gamesProvider);
    Navigator.of(context).pop();
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Wpisz nazwę kategorii.');
      return;
    }
    await _run(
      () => ref
          .read(catalogRepositoryProvider)
          .saveCategory(
            GameCategory(
              id: widget.category.id,
              name: name,
              icon: _icon,
              sortOrder: widget.category.sortOrder,
            ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final error = _error;
    return AlertDialog(
      scrollable: true,
      title: Text(_isNew ? 'Nowa kategoria' : 'Kategoria'),
      content: SizedBox(
        width: 360,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nazwa',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              children: [
                for (final e in categoryIcons.entries)
                  IconButton(
                    icon: Icon(e.value),
                    color: e.key == _icon ? accent : null,
                    isSelected: e.key == _icon,
                    onPressed: () => setState(() => _icon = e.key),
                  ),
              ],
            ),
            if (error != null)
              Text(error, style: const TextStyle(color: Colors.redAccent)),
          ],
        ),
      ),
      actions: [
        if (!_isNew)
          TextButton(
            onPressed: _busy
                ? null
                : () => _run(
                    () => ref
                        .read(catalogRepositoryProvider)
                        .deleteCategory(widget.category.id),
                  ),
            child: const Text('USUŃ'),
          ),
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
