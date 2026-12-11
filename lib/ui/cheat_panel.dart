import 'package:material_ui/material_ui.dart';

import '../models/catalog.dart';

/// Shows a cheat code, its unlock challenge and the warning the game gives.
class CheatPanel extends StatelessWidget {
  const CheatPanel({super.key, required this.entry});

  final CatalogEntry entry;

  @override
  Widget build(BuildContext context) {
    final details = entry.details;
    final input = (details['input'] as String?)?.trim() ?? '';
    final challenge = (details['challenge'] as String?)?.trim() ?? '';
    final note = (details['challengeNote'] as String?)?.trim() ?? '';
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 14),
        if (input.isNotEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('جهت‌ها روی D-pad', style: theme.textTheme.labelMedium),
                const SizedBox(height: 8),
                Text(
                  input,
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 4,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        Text(
          'گوشی را با جهت بالا باز کن، L1 و R1 را نگه دار و جهت‌ها را بزن. '
          'روی Xbox از LB و RB استفاده کن.',
          style: theme.textTheme.bodySmall,
        ),
        if (challenge.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text('چالش بازکردن', style: theme.textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(challenge, textDirection: TextDirection.ltr),
        ],
        if (note.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            note,
            textDirection: TextDirection.ltr,
            style: theme.textTheme.bodySmall,
          ),
        ],
        const SizedBox(height: 14),
        Text(
          'کد تا پایان نشست فعال است. تا آن زمان ذخیره و تروفی خاموش می‌ماند.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}
