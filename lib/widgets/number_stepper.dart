import 'package:material_ui/material_ui.dart';

/// Licznik „− 5 +”.
class NumberStepper extends StatelessWidget {
  const NumberStepper({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.large = false,
    this.color,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final bool large;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          iconSize: large ? 40 : 24,
          icon: const Icon(Icons.remove_circle_outline),
          tooltip: 'Mniej',
          onPressed: value > min ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: large ? 72 : 36,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              '$value',
              style: TextStyle(
                fontSize: large ? 48 : 18,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
          ),
        ),
        IconButton(
          iconSize: large ? 40 : 24,
          icon: const Icon(Icons.add_circle_outline),
          tooltip: 'Więcej',
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}
