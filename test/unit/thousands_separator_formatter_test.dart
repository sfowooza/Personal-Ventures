import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_ventures/core/utils/thousands_separator_formatter.dart';

void main() {
  const formatter = ThousandsSeparatorInputFormatter();

  TextEditingValue format(String text, int caret) {
    return formatter.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: caret),
      ),
    );
  }

  test('formats thousands and leaves the caret at the end', () {
    final result = format('1234567', 7);
    expect(result.text, '1,234,567');
    expect(result.selection.baseOffset, 9);
  });

  test('keeps the caret at the same digit when editing mid-number', () {
    final result = format('12934', 3);
    expect(result.text, '12,934');
    expect(result.selection.baseOffset, 4);
  });

  test('deleting a separator keeps the caret and the formatted text', () {
    final result = format('12,934', 3);
    expect(result.text, '12,934');
    expect(result.selection.baseOffset, 3);
  });

  test('preserves leading zeros instead of stripping them', () {
    expect(format('00123', 5).text, '00,123');
  });

  test('clearing the field resets text and caret', () {
    final result = format('', 0);
    expect(result.text, '');
    expect(result.selection.baseOffset, 0);
  });
}
