import '../../ui/shared.dart';

class IncomeSummaryCard extends StatelessWidget {
  const IncomeSummaryCard({
    super.key,
    required this.label,
    required this.value,
    required this.caption,
    required this.onTap,
    this.count = false,
  });
  final String label, value, caption;
  final bool count;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final text = AppTypography.style(12, FontWeight.w500, AppColors.accent);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: GlassPanel(
          grouped: true,
          minHeight: 108,
          gradient: count ? null : AppGradients.income,
          effect: AppGlassEffects.chart,
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: text),
              const SizedBox(height: 9),
              Text(
                value,
                style: AppTypography.style(count ? 34 : 32, FontWeight.w700),
              ),
              const SizedBox(height: 5),
              Text(caption, style: count ? AppTypography.caption : text),
            ],
          ),
        ),
      ),
    );
  }
}

class PaymentPeriodCard extends StatelessWidget {
  const PaymentPeriodCard(
    this.period,
    this.prefs,
    this.now,
    this.onTap, {
    super.key,
  });
  final Period period;
  final Preferences prefs;
  final DateTime now;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final state = period.state(now);
    final status = switch (state) {
      PayState.awaiting => 'Pendiente',
      PayState.partial => 'Parcial',
      _ => state.title,
    };
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: GlassPanel(
          grouped: true,
          minHeight: 67,
          effect: AppGlassEffects.period,
          padding: const EdgeInsets.fromLTRB(14, 10, 16, 10),
          child: Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, c) {
                    final dates = Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          monthName(period.worked),
                          style: AppTypography.style(14, FontWeight.w600),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Cobro en ${monthName(period.expected).toLowerCase()}',
                          style: AppTypography.style(
                            11,
                            FontWeight.w500,
                            AppColors.muted,
                          ),
                        ),
                      ],
                    );
                    final amounts = Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          compactMoney(period.generated, prefs),
                          style: AppTypography.section,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          status,
                          style: AppTypography.status.copyWith(
                            color: state == PayState.paid
                                ? AppColors.done
                                : AppColors.accent,
                          ),
                        ),
                      ],
                    );
                    if (c.maxWidth < 240 ||
                        MediaQuery.textScalerOf(context).scale(14) > 17 ||
                        compactMoney(period.generated, prefs).length > 9) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [dates, small, amounts],
                      );
                    }
                    return Row(
                      children: [
                        Expanded(flex: 6, child: dates),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(flex: 5, child: amounts),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              AppIcons.right.draw(size: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class StatCard extends StatelessWidget {
  final String value, label;
  final Color marker, foreground;
  const StatCard(
    this.value,
    this.label,
    this.marker,
    this.foreground, {
    super.key,
  });
  @override
  Widget build(BuildContext context) => GlassPanel(
    grouped: true,
    minHeight: 83,
    effect: AppGlassEffects.chart,
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 3,
          decoration: BoxDecoration(
            color: marker,
            borderRadius: BorderRadius.circular(AppRadius.bar),
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: Text(
            value,
            style: AppTypography.style(25, FontWeight.w700, foreground),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(3, 2, 3, 0),
          child: Text(label, style: AppTypography.caption),
        ),
      ],
    ),
  );
}

class StatPair extends StatelessWidget {
  final StatCard first, second;
  const StatPair(this.first, this.second, {super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      final scale = MediaQuery.textScalerOf(context).scale(12) / 12;
      final maxLength = first.value.length > second.value.length
          ? first.value.length
          : second.value.length;
      if (c.maxWidth < 250 * scale ||
          c.maxWidth < (maxLength * 17 * scale + 28) * 2 + AppSpacing.md) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [first, small, second],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: first),
          const SizedBox(width: AppSpacing.md),
          Expanded(child: second),
        ],
      );
    },
  );
}
