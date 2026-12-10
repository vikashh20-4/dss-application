import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/alert_record.dart';
import '../services/alerts_service.dart';
import '../widgets/alert_card.dart';
import '../widgets/brand_filter_chip.dart';
import '../widgets/empty_state.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/page_hero.dart';
import '../widgets/severity_summary.dart';

/// The Alerts screen: a summary of the alerts, filters by severity, and the
/// list. The header is the same connected navy block as the Home screen, with
/// the summary card floating over its lower edge. Labels come from config; the
/// alerts come from the alerts service.
///
/// NOTE: the backend has no alerts service yet, so these are sample alerts and
/// the screen shows a small "Sample data" tag (see AlertsTexts.sampleDataLabel).
class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});

  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  final List<AlertRecord> _all = sampleAlerts();

  // null means "All"; otherwise filter by this severity.
  AlertSeverity? _filter;

  @override
  Widget build(BuildContext context) {
    final texts = activeConfig.alerts;

    // How many alerts of each severity.
    final counts = {
      for (final s in AlertSeverity.values)
        s: _all.where((a) => a.severity == s).length,
    };
    final visible = _filter == null
        ? _all
        : _all.where((a) => a.severity == _filter).toList();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        PageHero(
          title: texts.title,
          subtitle: '${_all.length} ${texts.activeSuffix}',
          trailing: _sampleTag(texts),
          overlap: FadeSlideIn(
            delay: const Duration(milliseconds: 120),
            child: SeveritySummary(counts: counts),
          ),
        ),
        const SizedBox(height: 18),
        _filterRow(texts, counts),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child: Column(
            children: [
              if (visible.isEmpty)
                SizedBox(
                  height: 280,
                  child: EmptyState(
                    icon: Icons.verified_user_rounded,
                    color: AppColors.brandTeal,
                    title: texts.emptyTitle,
                    message: texts.emptyMessage,
                  ),
                )
              else
                for (var i = 0; i < visible.length; i++)
                  _alertRow(visible[i], i),
            ],
          ),
        ),
      ],
    );
  }

  /// A small amber tag on the navy header that says these are sample alerts
  /// (hidden if the label is empty in config).
  Widget? _sampleTag(AlertsTexts texts) {
    if (texts.sampleDataLabel.isEmpty) return null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.45)),
      ),
      child: Text(
        texts.sampleDataLabel,
        style: AppTextStyles.label.copyWith(
          color: const Color(0xFFFFD48A),
          fontWeight: FontWeight.w700,
          fontSize: 11,
          letterSpacing: 0.4,
        ),
      ),
    );
  }

  Widget _filterRow(AlertsTexts texts, Map<AlertSeverity, int> counts) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        // Let the selected chip's shadow show, and line up with the cards.
        clipBehavior: Clip.none,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        children: [
          BrandFilterChip(
            label: texts.filterAll,
            count: _all.length,
            selected: _filter == null,
            onTap: () => setState(() => _filter = null),
          ),
          for (final s in AlertSeverity.values) ...[
            const SizedBox(width: 8),
            BrandFilterChip(
              label: severityLabel(s, texts),
              dotColor: severityColor(s),
              accent: severityColor(s),
              count: counts[s],
              selected: _filter == s,
              onTap: () => setState(() => _filter = _filter == s ? null : s),
            ),
          ],
        ],
      ),
    );
  }

  Widget _alertRow(AlertRecord alert, int position) {
    return FadeSlideIn(
      // A key per alert, so newly shown alerts animate in when you filter.
      key: ValueKey('${alert.title}|${alert.station}|${alert.time}'),
      delay: Duration(milliseconds: 60 * position.clamp(0, 8)),
      offsetY: 16,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AlertCard(alert),
      ),
    );
  }
}
