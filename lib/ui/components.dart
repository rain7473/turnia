import 'package:go_router/go_router.dart';

import 'design/glass.dart';
import 'design/tokens.dart';
import 'material.dart';

class AppScaffold extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? action, footer;
  final bool back, standalone;
  final int? navIndex;
  final VoidCallback? onTitleTap;
  final List<Widget> children;
  final ScrollController? controller;
  const AppScaffold({
    super.key,
    required this.title,
    this.subtitle,
    this.action,
    this.footer,
    this.back = false,
    this.standalone = false,
    this.navIndex,
    this.onTitleTap,
    this.controller,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: back
              ? AppTypography.style(26, FontWeight.w700)
              : AppTypography.title,
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(subtitle!, style: AppTypography.subtitle),
        ],
      ],
    );
    final header = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (back) ...[
          GlassIconButton(
            AppIcons.left,
            'Volver',
            () => Navigator.maybePop(context),
          ),
          const SizedBox(width: 13),
        ],
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: back ? 5 : 6),
            child: onTitleTap == null
                ? titleBlock
                : Semantics(
                    button: true,
                    child: InkWell(onTap: onTitleTap, child: titleBlock),
                  ),
          ),
        ),
        if (action != null) ...[const SizedBox(width: 6), action!],
      ],
    );
    final body = SafeArea(
      bottom: (back && navIndex == null) || standalone,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 620),
          child: ListView(
            controller: controller,
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: EdgeInsets.fromLTRB(
              AppSpacing.margin,
              back ? 13 : 18,
              AppSpacing.margin,
              back && navIndex == null ? 24 : 20,
            ),
            children: [
              header,
              SizedBox(height: back ? 21 : 16),
              ...children,
              if (footer != null) ...[const SizedBox(height: 18), footer!],
            ],
          ),
        ),
      ),
    );
    if (!back) return body;
    return AtmosphericBackground(
      child: Scaffold(
        body: body,
        bottomNavigationBar: navIndex == null
            ? null
            : FloatingBottomNavigation(
                index: navIndex!,
                onSelect: (i) {
                  final router = GoRouter.of(context);
                  Navigator.of(
                    context,
                    rootNavigator: true,
                  ).popUntil((r) => r.isFirst);
                  router.go(FloatingBottomNavigation.items[i].$1);
                },
              ),
      ),
    );
  }
}

class FloatingBottomNavigation extends StatelessWidget {
  static const items = [
    ('/', 'Inicio', AppIcons.home),
    ('/calendario', 'Calendario', AppIcons.calendar),
    ('/turnos', 'Turnos', AppIcons.list),
    ('/ingresos', 'Ingresos', AppIcons.barChart),
    ('/ajustes', 'Ajustes', AppIcons.settings),
  ];
  final int index;
  final ValueChanged<int> onSelect;
  const FloatingBottomNavigation({
    super.key,
    required this.index,
    required this.onSelect,
  });
  @override
  Widget build(BuildContext context) {
    final narrow = MediaQuery.sizeOf(context).width < 350;
    return SafeArea(
      top: false,
      minimum: EdgeInsets.only(
        left: narrow ? 8 : AppSpacing.navMargin,
        right: narrow ? 8 : AppSpacing.navMargin,
        bottom: 20,
      ),
      child: Align(
        heightFactor: 1,
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580),
          child: GlassPanel(
            effect: AppGlassEffects.navigation,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(
                    child: Semantics(
                      selected: index == i,
                      button: true,
                      label: items[i].$2,
                      excludeSemantics: true,
                      child: InkWell(
                        onTap: () => onSelect(i),
                        borderRadius: BorderRadius.circular(AppRadius.tile),
                        child: AnimatedContainer(
                          duration: AppMotion.of(context),
                          curve: AppMotion.curve,
                          decoration: BoxDecoration(
                            color: index == i
                                ? AppColors.fill(AppColors.selected)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(AppRadius.tile),
                          ),
                          constraints: const BoxConstraints(minHeight: 52),
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              items[i].$3.draw(size: 21),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  items[i].$2,
                                  style: AppTypography.style(
                                    10,
                                    index == i
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                    index == i
                                        ? AppColors.primary
                                        : AppColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class GlassIconButton extends StatelessWidget {
  final AppIcons icon;
  final String tooltip;
  final VoidCallback onPressed;
  const GlassIconButton(this.icon, this.tooltip, this.onPressed, {super.key});
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.action),
        child: GlassPanel(
          grouped: true,
          radius: AppRadius.action,
          effect: AppGlassEffects.action,
          padding: EdgeInsets.zero,
          child: SizedBox.square(
            dimension: AppSpacing.action,
            child: Center(child: icon.draw(size: 20)),
          ),
        ),
      ),
    ),
  );
}

class PrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const PrimaryButton(this.label, this.onPressed, {super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(AppRadius.tile),
      boxShadow: onPressed == null ? null : AppShadows.primary,
    ),
    child: FilledButton(
      onPressed: onPressed,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: AppTypography.style(15, FontWeight.w600, AppColors.white),
      ),
    ),
  );
}

class SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  const SecondaryButton(this.label, this.onPressed, {super.key});
  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: AppTypography.style(14, FontWeight.w600, AppColors.primary),
    ),
  );
}

class GlassSelector<T> extends StatelessWidget {
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;
  const GlassSelector({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => GlassPanel(
    grouped: true,
    effect: AppGlassEffects.segment,
    radius: AppRadius.segment,
    padding: const EdgeInsets.all(4),
    child: LayoutBuilder(
      builder: (context, box) {
        final tight =
            box.maxWidth / options.length <
            MediaQuery.textScalerOf(context).scale(12) * 6.6;
        Widget part(T key, String label) {
          final selected = key == value;
          return Semantics(
            button: true,
            selected: selected,
            child: InkWell(
              onTap: () => onChanged(key),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: AnimatedContainer(
                duration: AppMotion.of(context),
                curve: AppMotion.curve,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                constraints: const BoxConstraints(minHeight: 34),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTypography.style(
                    12,
                    selected ? FontWeight.w600 : FontWeight.w500,
                    selected ? AppColors.white : AppColors.muted,
                  ),
                ),
              ),
            ),
          );
        }

        if (tight && options.length > 2) {
          return Wrap(
            children: [
              for (final v in options.entries)
                SizedBox(
                  width:
                      box.maxWidth /
                      (box.maxWidth <
                              MediaQuery.textScalerOf(context).scale(12) * 14
                          ? 1
                          : 2),
                  child: part(v.key, v.value),
                ),
            ],
          );
        }
        return Row(
          children: [
            for (final v in options.entries)
              Expanded(child: part(v.key, v.value)),
          ],
        );
      },
    ),
  );
}

class StatusBadge extends StatelessWidget {
  final String text;
  final Color background;
  final Color? foreground;
  final double horizontal;
  const StatusBadge(
    this.text,
    this.background, {
    super.key,
    this.foreground,
    this.horizontal = 16,
  });
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: AppColors.fill(background),
      borderRadius: BorderRadius.circular(AppRadius.pill),
    ),
    padding: EdgeInsets.symmetric(horizontal: horizontal, vertical: 6),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: AppTypography.status.copyWith(
        color: AppColors.text(foreground ?? AppColors.ink),
      ),
    ),
  );
}

Future<T?> actionSheet<T>(
  BuildContext context,
  String title,
  List<(T, String, AppIcons)> choices, {
  String? subtitle,
}) => showModalBottomSheet<T>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  builder: (c) => SafeArea(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .78),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        children: [
          ListTile(
            title: Text(title, style: AppTypography.section),
            subtitle: subtitle == null
                ? null
                : Text(subtitle, style: AppTypography.subtitle),
          ),
          const Divider(),
          for (final v in choices)
            ListTile(
              leading: v.$3.draw(
                size: 20,
                color: v.$3 == AppIcons.trash
                    ? AppColors.danger
                    : AppColors.ink,
              ),
              title: Text(v.$2),
              onTap: () => Navigator.pop(c, v.$1),
            ),
        ],
      ),
    ),
  ),
);
