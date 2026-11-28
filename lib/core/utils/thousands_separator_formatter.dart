import 'package:flutter/services.dart';

/// Formats digit input with thousands separators while keeping the caret at the
/// same digit position, so typing or deleting in the middle of an amount works.
///
/// Replaces the eight copy-pasted private formatters that forced the caret to
/// the end of the string on every keystroke.
class ThousandsSeparatorInputFormatter extends TextInputFormatter {
  const ThousandsSeparatorInputFormatter();

  static final RegExp _nonDigits = RegExp(r'[^0-9]');

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final int caret =
        newValue.selection.baseOffset.clamp(0, newValue.text.length);
    final String digits = newValue.text.replaceAll(_nonDigits, '');
    final int digitsBeforeCaret =
        newValue.text.substring(0, caret).replaceAll(_nonDigits, '').length;

    if (digits.isEmpty) {
      return newValue.copyWith(
        text: '',
        selection: const TextSelection.collapsed(offset: 0),
      );
    }

    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(digits[i]);
    }
    final String formatted = buffer.toString();

    int seenDigits = 0;
    int newOffset = 0;
    for (int i = 0; i < formatted.length; i++) {
      if (formatted.codeUnitAt(i) != 44) {
        if (seenDigits == digitsBeforeCaret) break;
        seenDigits++;
      }
      newOffset = i + 1;
    }
    newOffset = newOffset.clamp(0, formatted.length);

    return newValue.copyWith(
      text: formatted,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }
}
