import 'package:businessbuddy/utils/exported_path.dart';

/// Theme toggle button with optional label for better clarity
class ThemeToggleButton extends StatelessWidget {
  const ThemeToggleButton({
    super.key,
    this.showLabel = false, // Option to show text label
    this.labelPosition = LabelPosition.right,
  });

  final bool showLabel;
  final LabelPosition labelPosition;

  @override
  Widget build(BuildContext context) {
    final isLightMode = Theme.of(context).brightness == Brightness.light;
    final themeLabel = isLightMode ? 'Light Mode' : 'Dark Mode';
    final nextTheme = isLightMode ? 'Switch to Dark' : 'Switch to Light';

    final buttonContent = Column(
      mainAxisSize: MainAxisSize.min,
      children: [

        _buildToggleButton(context, isLightMode, nextTheme),
        if (showLabel && labelPosition == LabelPosition.left)
          _buildLabel(context, themeLabel),
        // if (showLabel && labelPosition == LabelPosition.right)
        //   _buildLabel(context, themeLabel),
      ],
    );

    return Semantics(
      label: 'Theme toggle button. Currently in $themeLabel. $nextTheme mode',
      child: buttonContent,
    );
  }

  Widget _buildToggleButton(BuildContext context, bool isLightMode, String nextTheme) {
    return Tooltip(
      message: nextTheme,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            HapticFeedback.lightImpact();
            getIt<ThemeController>().toggleTheme();
          },
          borderRadius: BorderRadius.circular(12),
          splashColor: isLightMode ? Colors.grey.shade300 : Colors.grey.shade700,
          highlightColor: isLightMode ? Colors.grey.shade200 : Colors.grey.shade800,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(scale: animation, child: child),
                );
              },
              child: HugeIcon(
                key: ValueKey(isLightMode),
                icon: isLightMode
                    ? HugeIcons.strokeRoundedSun01
                    : HugeIcons.strokeRoundedMoon02,
                color: primaryBlack,
                size: 22,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(BuildContext context, String themeLabel) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Text(
        themeLabel,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}

enum LabelPosition { left, right }