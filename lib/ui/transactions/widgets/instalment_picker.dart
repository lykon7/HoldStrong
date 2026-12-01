import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme.dart';

/// Picks how many instalments a recurring transaction runs for.
/// A null [value] means it repeats forever.
class InstalmentPicker extends StatefulWidget {
  const InstalmentPicker({
    super.key,
    required this.value,
    required this.onChanged,
    required this.accent,
    this.min = 2,
  });

  final int? value;
  final ValueChanged<int?> onChanged;
  final Color accent;

  /// Smallest plan length accepted from the custom field.
  final int min;

  static const presets = [3, 4, 6];

  @override
  State<InstalmentPicker> createState() => _InstalmentPickerState();
}

class _InstalmentPickerState extends State<InstalmentPicker> {
  late final TextEditingController _customCtrl;

  bool get _isCustom =>
      widget.value != null && !InstalmentPicker.presets.contains(widget.value);

  @override
  void initState() {
    super.initState();
    _customCtrl = TextEditingController(
      text: _isCustom ? '${widget.value}' : '',
    );
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    super.dispose();
  }

  void _select(int? value) {
    _customCtrl.clear();
    FocusScope.of(context).unfocus();
    widget.onChanged(value);
  }

  void _onCustomChanged(String text) {
    final n = int.tryParse(text);
    if (n != null && n >= widget.min) {
      widget.onChanged(n);
    } else if (text.isEmpty || _isCustom) {
      // Cleared or invalid custom value: fall back to repeating forever.
      widget.onChanged(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _chip('NO END', widget.value == null, () => _select(null)),
        for (final n in InstalmentPicker.presets)
          _chip('$n×', widget.value == n, () => _select(n)),
        SizedBox(
          width: 90,
          child: TextField(
            controller: _customCtrl,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            onChanged: _onCustomChanged,
            style: TextStyle(
              fontFamily: 'IBMPlexMono',
              fontSize: 12,
              color: _isCustom ? widget.accent : AppColors.textPrimary,
            ),
            decoration: const InputDecoration(
              hintText: 'OTHER',
              isDense: true,
              contentPadding: EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _chip(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? widget.accent.withOpacity(0.15)
              : AppColors.backgroundElevated,
          border: Border.all(
            color: selected ? widget.accent : AppColors.cardBorder,
            width: selected ? 1.5 : 1,
          ),
          borderRadius: BorderRadius.circular(2),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'IBMPlexMono',
            fontSize: 12,
            letterSpacing: 1,
            color: selected ? widget.accent : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
