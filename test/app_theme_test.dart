import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lernolino/app_theme.dart';

void main() {
  test('Theme nutzt die kindgerechten Design-Tokens', () {
    final theme = AppTheme.light;

    expect(theme.colorScheme.primary, equals(AppColors.primary));
    expect(theme.colorScheme.onPrimary, equals(AppColors.onPrimary));
    expect(theme.colorScheme.onSurface, equals(AppColors.text));
    expect(theme.scaffoldBackgroundColor, equals(AppColors.puzzleGradientBottom));
  });

  test('Typografie-Größen folgen dem Entwurf', () {
    expect(AppTextStyles.title.fontSize, equals(30));
    expect(AppTextStyles.progress.fontSize, equals(19));
    expect(AppTextStyles.label.fontSize, equals(15));
  });

  test('Hintergrund-Verläufe enthalten die Soll-Farben', () {
    expect(AppGradients.puzzle.colors.first, equals(const Color(0xFF79C4F5)));
    expect(AppGradients.puzzle.colors.last, equals(const Color(0xFFE9F7FF)));
    expect(AppGradients.book.colors.first, equals(const Color(0xFFFFE7C2)));
    expect(AppGradients.book.colors.last, equals(const Color(0xFFFFF6E8)));
  });
}
