import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/errors.dart';
import '../state/auth_providers.dart';
import '../state/media_provider.dart';
import '../state/pilot_host.dart';
import '../state/settings_provider.dart';
import 'phones_dialog.dart';
import 'rules_dialog.dart';
import 'show/soundboard.dart';

/// Wspólny szkielet ekranu: tytuł, dom, zasady, treść o rozsądnej szerokości.
class AppPage extends ConsumerWidget {
  const AppPage({
    super.key,
    required this.title,
    required this.child,
    this.backTo = '/',
    this.actions = const [],
    this.maxWidth = 1100,
    this.background,
  });

  final String title;
  final Widget child;
  final String backTo;
  final List<Widget> actions;
  final double maxWidth;

  /// Zdjęcie na całe tło, przyciemnione dla czytelności.
  final ImageProvider? background;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasMedia = ref.watch(mediaLibraryProvider).value != null;
    final tv = ref.watch(tvModeProvider);
    final takesPhones =
        ref.watch(isHostProvider) && ref.watch(pilotWantedProvider);
    final photo = background;
    final page = Scaffold(
      backgroundColor: photo == null ? null : Colors.transparent,
      appBar: AppBar(
        title: Text(title),
        leading: IconButton(
          icon: Icon(backTo == '/' ? Icons.home : Icons.arrow_back),
          tooltip: backTo == '/' ? 'Strona startowa' : 'Wróć',
          onPressed: () => context.go(backTo),
        ),
        actions: [
          ...actions,
          if (takesPhones)
            IconButton(
              icon: const Icon(Icons.smartphone),
              tooltip: 'Telefony',
              onPressed: () => showPhonesDialog(context, ref),
            ),
          if (hasMedia)
            IconButton(
              icon: const Icon(Icons.campaign),
              tooltip: 'Soundboard',
              onPressed: () => showSoundboard(context),
            ),
          IconButton(
            icon: const Icon(Icons.menu_book),
            tooltip: 'Zasady punktacji',
            onPressed: () => showRulesDialog(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: tv ? maxWidth * 1.4 : maxWidth,
            ),
            child: child,
          ),
        ),
      ),
    );
    if (photo == null) return page;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.background,
        image: DecorationImage(
          image: photo,
          fit: BoxFit.cover,
          opacity: 0.35,
          // Uszkodzony plik = zwykłe ciemne tło.
          onError: (_, _) {},
        ),
      ),
      child: page,
    );
  }
}

/// Karta z opcjonalnym nagłówkiem.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.borderColor,
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final header = title;
    final border = borderColor;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: border == null
            ? BorderSide.none
            : BorderSide(color: border, width: 2),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (header != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      header,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Dostępne (●) i zużyte (✕) Jokery.
class JokerDots extends StatelessWidget {
  const JokerDots({
    super.key,
    required this.left,
    required this.total,
    required this.color,
  });

  final int left;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Jokery: $left z $total',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Icon(
                i < left ? Icons.star : Icons.star_outline,
                size: 18,
                color: i < left ? color : AppColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}

/// Ładowanie / błąd z ponowieniem / dane.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.requireValue);
    final error = value.error;
    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 48),
              const SizedBox(height: 12),
              Text(friendlyError(error), textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: onRetry,
                child: const Text('SPRÓBUJ PONOWNIE'),
              ),
            ],
          ),
        ),
      );
    }
    return const Center(child: CircularProgressIndicator());
  }
}

/// Informacja dla gościa: podgląd bez sterowania.
class ReadOnlyNotice extends StatelessWidget {
  const ReadOnlyNotice({super.key});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      child: Row(
        children: [
          const Icon(Icons.visibility),
          const SizedBox(width: 12),
          const Expanded(child: Text('Tylko podgląd. Zaloguj się, by grać.')),
          TextButton(
            onPressed: () => context.go('/logowanie'),
            child: const Text('ZALOGUJ'),
          ),
        ],
      ),
    );
  }
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Uruchamia [action], a błąd pokazuje jako komunikat (albo oddaje do
/// [onError], np. w oknie dialogowym). Zwraca, czy się udało.
Future<bool> guard(
  BuildContext context,
  Future<void> Function() action, {
  ValueChanged<String>? onError,
}) async {
  try {
    await action();
    return true;
  } catch (error) {
    if (context.mounted) {
      final message = friendlyError(error);
      if (onError == null) {
        showMessage(context, message);
      } else {
        onError(message);
      }
    }
    return false;
  }
}

Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('ANULUJ'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return result ?? false;
}
