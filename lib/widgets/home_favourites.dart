import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../core/favourites_store.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/geo_point.dart';
import 'fade_slide_in.dart';
import 'section_header.dart';

/// The user's favourite stations as a swipeable row of cards on the Home
/// screen. Tapping a card opens that station's details. Hidden when there are
/// no favourites.
class HomeFavourites extends StatelessWidget {
  final List<GeoPoint> rtdasPoints;
  final ValueChanged<GeoPoint> onOpenStation;

  const HomeFavourites({
    super.key,
    required this.rtdasPoints,
    required this.onOpenStation,
  });

  @override
  Widget build(BuildContext context) {
    final texts = activeConfig.dashboard;
    return ListenableBuilder(
      listenable: FavouritesStore.instance,
      builder: (context, _) {
        final favIds = FavouritesStore.instance.ids;
        final byId = {
          for (final p in rtdasPoints)
            if (p.stationId.isNotEmpty) p.stationId: p,
        };
        final points = [
          for (final id in favIds)
            if (byId[id] != null) byId[id]!,
        ];
        if (points.isEmpty) return const SizedBox.shrink();

        return Padding(
          padding: const EdgeInsets.only(bottom: 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SectionHeader(
                  title: texts.favouritesTitle,
                  subtitle: texts.favouritesSubtitle,
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 124,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  clipBehavior: Clip.none,
                  itemCount: points.length,
                  separatorBuilder: (context, i) => const SizedBox(width: 12),
                  itemBuilder: (context, i) => FadeSlideIn(
                    delay: Duration(milliseconds: 80 * i),
                    offsetY: 14,
                    child: _card(points[i], texts.viewDetails),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card(GeoPoint p, String viewDetails) {
    final radius = BorderRadius.circular(20);
    final type = p.stationType.trim();
    return Container(
      width: 212,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: AppColors.brandNavy.withValues(alpha: 0.07),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.brandLine),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => onOpenStation(p),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      height: 28,
                      width: 28,
                      decoration: BoxDecoration(
                        color: AppColors.warning.withValues(alpha: 0.16),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.star_rounded,
                          size: 17, color: AppColors.warning),
                    ),
                    const Spacer(),
                    if (type.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 9, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.brandCanvas,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          type,
                          style: AppTextStyles.label.copyWith(
                            color: AppColors.brandInk,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                  ],
                ),
                const Spacer(),
                Text(
                  p.name.isEmpty ? p.stationId : p.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    color: AppColors.brandNavy,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Text(
                      viewDetails,
                      style: AppTextStyles.label.copyWith(
                        color: AppColors.brandBlue,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                        letterSpacing: 0.1,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(Icons.arrow_forward_rounded,
                        size: 14, color: AppColors.brandBlue),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
