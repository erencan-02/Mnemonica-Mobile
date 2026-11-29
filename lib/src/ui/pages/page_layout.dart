import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// A scrolling study page: a short description, optional actions, then the content, which gets the
/// usable width (at most a tablet column).
class StudyPage extends StatelessWidget {
  const StudyPage({super.key, required this.description, this.actions = const [], required this.builder});

  final String description;
  final List<Widget> actions;
  final Widget Function(BuildContext context, double width) builder;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      top: false,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = min(constraints.maxWidth - 24, 720.0);
          return SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: width,
                child: Column(
                  spacing: 14,
                  children: [
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    if (actions.isNotEmpty)
                      Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: actions),
                    builder(context, width),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
