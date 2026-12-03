import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../services/app_state.dart';

class AdminAppearanceSheet extends StatelessWidget {
  const AdminAppearanceSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final lang = state.activeLanguage;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.palette_outlined, color: AppTheme.accent),
                const SizedBox(width: 10),
                Text(
                  AppStrings.tr(lang, 'customize_app'),
                  style: const TextStyle(
                      fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // 1. Language Selection (English, Tamil, Malayalam)
            const Text('App Language (Admin Choice)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final entry in const [
                  ('en', 'English'),
                  ('ta', 'தமிழ் (Tamil)'),
                  ('ml', 'മലയാളം (Malayalam)'),
                ])
                  ChoiceChip(
                    label: Text(entry.$2),
                    selected: state.activeLanguage == entry.$1,
                    onSelected: (_) =>
                        state.updateBusinessAppearance(languageCode: entry.$1),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // 2. Theme Preset Selection
            const Text('Select App Theme',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final preset in AppTheme.presets)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        state.updateBusinessAppearance(themeKey: preset.key),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: state.activeThemeKey == preset.key
                            ? preset.accentLight
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: state.activeThemeKey == preset.key
                              ? preset.accent
                              : const Color(0xFFE2E8F0),
                          width: state.activeThemeKey == preset.key ? 2 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CircleAvatar(
                            radius: 10,
                            backgroundColor: preset.primary,
                            child: CircleAvatar(
                              radius: 5,
                              backgroundColor: preset.accent,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(preset.label,
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),

            // 3. Brand Icon Selection
            const Text('Select PG Brand Icon',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final entry in AppTheme.brandIcons.entries)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () =>
                        state.updateBusinessAppearance(iconKey: entry.key),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: state.activeIconKey == entry.key
                            ? AppTheme.accentLight
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: state.activeIconKey == entry.key
                              ? AppTheme.accent
                              : const Color(0xFFE2E8F0),
                          width: state.activeIconKey == entry.key ? 2 : 1,
                        ),
                      ),
                      child: Icon(entry.value,
                          color: AppTheme.primary, size: 26),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Apply'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
