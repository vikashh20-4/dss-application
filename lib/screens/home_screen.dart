import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/geo_point.dart';
import '../services/home_service.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/home_distribution.dart';
import '../widgets/home_favourites.dart';
import '../widgets/home_hero.dart';
import '../widgets/home_mini_map.dart';
import '../widgets/kpi_card.dart';
import '../widgets/section_header.dart';
import '../widgets/skeleton_box.dart';
import 'rtdas_detail_screen.dart';

/// The Home screen.
///
/// A short navy hero (logo and app name), three headline numbers that
/// overlap it, the favourite stations, a real map preview, and the station
/// types. Everything comes from the live backend. Pull down to refresh.
class HomeScreen extends StatefulWidget {
  /// Called when the user taps the map preview — switches to the Map tab.
  final VoidCallback? onOpenMap;

  const HomeScreen({super.key, this.onOpenMap});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// The last result from the backend (kept on screen while refreshing).
  HomeSummary? _data;
  bool _loadingFirst = true; // no good data yet: show the placeholders

  /// Height of the hero below the status bar, and how far the cards overlap it.
  static const double _heroBody = 190;
  static const double _cardOverlap = 70;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// Loads the data. Used on open, on pull-to-refresh and by the Retry button.
  Future<void> _load() async {
    final hadGoodData = _data?.ok == true;
    // Only show the placeholders when there is nothing good on screen yet.
    if (!hadGoodData) setState(() => _loadingFirst = true);

    final result = await loadHomeSummary();
    if (!mounted) return;

    setState(() {
      _loadingFirst = false;
      // If a refresh fails, keep showing the last good data.
      if (result.ok || !hadGoodData) _data = result;
    });

    if (!result.ok && hadGoodData) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(activeConfig.dashboard.loadError)),
      );
    }
  }

  void _openStation(GeoPoint p) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RtdasDetailScreen(
        stationId: p.stationId,
        stationName: p.name,
        stationType: p.stationType.trim(),
        project: '${p.props['project_name'] ?? ''}',
        lat: p.lat,
        lng: p.lng,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;
    final data = _data;
    final loaded = data != null && data.ok;
    final failed = !_loadingFirst && !loaded;

    return RefreshIndicator(
      color: AppColors.brandBlue,
      backgroundColor: Colors.white,
      edgeOffset: topInset + 8,
      onRefresh: _load,
      child: ListView(
        padding: EdgeInsets.zero,
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          _header(topInset, loaded: loaded, failed: failed, data: data),
          const SizedBox(height: 28),
          if (_loadingFirst) _skeletonBody(),
          if (failed) _errorCard(data?.error),
          if (loaded) ..._body(data),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // --- Hero + the three headline cards --------------------------------------

  Widget _header(double topInset,
      {required bool loaded, required bool failed, HomeSummary? data}) {
    final heroHeight = topInset + _heroBody;
    final showCards = !failed;
    final total = showCards ? heroHeight + KpiCard.height - _cardOverlap : heroHeight;

    return SizedBox(
      height: total,
      child: Stack(
        clipBehavior: Clip.none, // let the cards' shadows spill out
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: heroHeight,
            child: HomeHero(
              topInset: topInset,
              height: heroHeight,
              bottomReserve: showCards ? _cardOverlap : 0,
            ),
          ),
          if (showCards)
            Positioned(
              top: heroHeight - _cardOverlap,
              left: 16,
              right: 16,
              height: KpiCard.height,
              child: loaded ? _kpiRow(data!) : _kpiSkeleton(),
            ),
        ],
      ),
    );
  }

  Widget _kpiRow(HomeSummary data) {
    final texts = activeConfig.dashboard;
    final noForecast = data.forecastPoints.isEmpty;

    return Row(
      children: [
        Expanded(
          child: FadeSlideIn(
            child: KpiCard(
              icon: Icons.sensors_rounded,
              accent: AppColors.brandBlue,
              caption: texts.totalStationsLabel,
              value: data.totalStations,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FadeSlideIn(
            delay: const Duration(milliseconds: 90),
            child: KpiCard(
              icon: Icons.category_rounded,
              accent: AppColors.brandTeal,
              caption: texts.stationTypesLabel,
              value: data.typeCounts.length,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: FadeSlideIn(
            delay: const Duration(milliseconds: 180),
            child: KpiCard(
              icon: Icons.trending_up_rounded,
              accent: AppColors.warning,
              caption: texts.forecastingLabel,
              value: noForecast ? null : data.forecastPoints.length,
              badge: noForecast ? texts.loginBadge : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _kpiSkeleton() {
    return const Row(
      children: [
        Expanded(child: SkeletonBox(height: KpiCard.height, radius: 20)),
        SizedBox(width: 10),
        Expanded(child: SkeletonBox(height: KpiCard.height, radius: 20)),
        SizedBox(width: 10),
        Expanded(child: SkeletonBox(height: KpiCard.height, radius: 20)),
      ],
    );
  }

  // --- Sections --------------------------------------------------------------

  List<Widget> _body(HomeSummary data) {
    final config = activeConfig;
    final texts = config.dashboard;

    return [
      HomeFavourites(
        rtdasPoints: data.rtdasPoints,
        onOpenStation: _openStation,
      ),
      FadeSlideIn(
        delay: const Duration(milliseconds: 260),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: texts.mapTitle,
                subtitle: config.regionalNetworkName,
                actionLabel: texts.openMap,
                onAction: widget.onOpenMap,
              ),
              const SizedBox(height: 14),
              HomeMiniMap(
                forecastPoints: data.forecastPoints,
                rtdasPoints: data.rtdasPoints,
                onOpen: () => widget.onOpenMap?.call(),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 28),
      FadeSlideIn(
        delay: const Duration(milliseconds: 380),
        child: HomeDistribution(
          types: data.typeCounts,
          total: data.totalStations,
        ),
      ),
    ];
  }

  Widget _skeletonBody() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SkeletonBox(width: 150, height: 20, radius: 8),
          SizedBox(height: 14),
          SkeletonBox(height: 224, radius: 22),
          SizedBox(height: 28),
          SkeletonBox(width: 130, height: 20, radius: 8),
          SizedBox(height: 14),
          SkeletonBox(height: 250, radius: 20),
        ],
      ),
    );
  }

  Widget _errorCard(String? message) {
    final texts = activeConfig.dashboard;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.brandLine),
        ),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_rounded,
                size: 34, color: AppColors.brandInkSoft),
            const SizedBox(height: 12),
            Text(
              message ?? texts.loadError,
              textAlign: TextAlign.center,
              style: AppTextStyles.body.copyWith(color: AppColors.brandInk),
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: _load, child: Text(texts.retry)),
          ],
        ),
      ),
    );
  }
}
