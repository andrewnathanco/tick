import 'package:material_ui/material_ui.dart';

enum AppButtonVariant {
  primary,
  secondary,
  text,

  /// For actions that can't be undone, such as deleting: filled in the
  /// theme's error color.
  destructive,
}

/// The shared button used across the app.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.fullWidth = false,
  });

  final String label;

  /// Pass null to disable the button.
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;

  /// Shows a spinner and disables the button.
  final bool isLoading;

  /// Stretches the button to the width of its parent.
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final action = isLoading ? null : onPressed;
    final child = Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        if (isLoading)
          const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        else if (icon != null)
          Icon(icon, size: 18),
        Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
      ],
    );

    final button = switch (variant) {
      AppButtonVariant.primary => FilledButton(onPressed: action, child: child),
      AppButtonVariant.secondary => OutlinedButton(
        onPressed: action,
        child: child,
      ),
      AppButtonVariant.text => TextButton(onPressed: action, child: child),
      AppButtonVariant.destructive => FilledButton(
        onPressed: action,
        style: FilledButton.styleFrom(
          backgroundColor: Theme.of(context).colorScheme.error,
          foregroundColor: Theme.of(context).colorScheme.onError,
        ),
        child: child,
      ),
    };

    return fullWidth ? SizedBox(width: double.infinity, child: button) : button;
  }
}
