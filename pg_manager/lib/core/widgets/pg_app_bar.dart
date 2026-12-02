import 'package:flutter/material.dart';
import 'package:pg_manager/core/theme/app_colors.dart';

class PgAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PgAppBar({
    required this.title,
    super.key,
    this.subtitle,
    this.showBackButton = true,
    this.leading,
    this.actions,
    this.onBack,
  });

  final String title;
  final String? subtitle;
  final bool showBackButton;
  final Widget? leading;
  final List<Widget>? actions;
  final VoidCallback? onBack;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textTheme = Theme.of(context).textTheme;

    return AppBar(
      automaticallyImplyLeading: false,
      leading: leading ??
          (showBackButton && Navigator.of(context).canPop()
              ? IconButton(
                  icon: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    size: 19,
                    color: colors.textPrimary,
                  ),
                  onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                  tooltip: 'Back',
                )
              : null),
      title: subtitle == null
          ? Text(title, style: textTheme.headlineSmall)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(title, style: textTheme.headlineSmall),
                Text(
                  subtitle!,
                  style: textTheme.bodySmall?.copyWith(color: colors.textSecondary),
                ),
              ],
            ),
      actions: actions,
    );
  }
}