import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/station.dart';
import '../models/station_style.dart';

/// One monitoring station in the Stations list. A colour-coded card keyed to the
/// station kind: a gradient icon tile and a matching accent stripe, the name
/// with its ID, the project and coordinates, chips for its type(s), and a
/// favourite star. The card sinks slightly while pressed, and the star pops
/// when it is toggled.
class StationCard extends StatefulWidget {
  final Station data;
  final VoidCallback? onTap;
  final bool isFavourite;
  final VoidCallback? onToggleFavourite;

  const StationCard(
    this.data, {
    super.key,
    this.onTap,
    this.isFavourite = false,
    this.onToggleFavourite,
  });

  @override
  State<StationCard> createState() => _StationCardState();
}

class _StationCardState extends State<StationCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (mounted) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final style = stationStyleFor(data.type);
    final parts = stationTypeParts(data.type);
    final accent = style.color;
    final radius = BorderRadius.circular(22);

    return AnimatedScale(
      scale: _pressed ? 0.975 : 1,
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(
              color: accent.withValues(alpha: _pressed ? 0.06 : 0.12),
              blurRadius: 22,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            // Favourites keep a soft amber outline; the rest use the hairline.
            side: BorderSide(
              color: widget.isFavourite
                  ? AppColors.warning.withValues(alpha: 0.65)
                  : AppColors.brandLine,
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onTap,
            onHighlightChanged: _setPressed,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _accentStripe(accent),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(13, 13, 6, 13),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _iconTile(style),
                              const SizedBox(width: 13),
                              Expanded(child: _titleBlock(data)),
                              _star(),
                            ],
                          ),
                          if (parts.isNotEmpty) ...[
                            const SizedBox(height: 11),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [for (final p in parts) _typeChip(p, accent)],
                            ),
                          ],
                          const SizedBox(height: 11),
                          _metaRow(data),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The colour stripe down the left edge, keyed to the station kind.
  Widget _accentStripe(Color accent) {
    return Container(
      width: 5,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [accent, accent.withValues(alpha: 0.45)],
        ),
      ),
    );
  }

  Widget _titleBlock(Station data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          data.name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.bodyLarge.copyWith(
            color: AppColors.brandNavy,
            fontWeight: FontWeight.w700,
            fontSize: 15.5,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 5),
        Row(
          children: [
            _idPill(data.id),
            if (data.project.isNotEmpty) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  data.project,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.label.copyWith(
                    color: AppColors.brandInkSoft,
                    fontSize: 12,
                    letterSpacing: 0.1,
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// A small "#1234" chip for the station's backend id.
  Widget _idPill(String id) {
    if (id.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: AppColors.brandLine),
      ),
      child: Text(
        '#$id',
        style: AppTextStyles.label.copyWith(
          color: AppColors.brandInk,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  /// A pin, the coordinates, and a chevron hinting that the card opens.
  Widget _metaRow(Station data) {
    return Row(
      children: [
        Icon(Icons.place_rounded, size: 15, color: AppColors.brandBlue.withValues(alpha: 0.85)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            _coords(data),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.label.copyWith(
              color: AppColors.brandInkSoft,
              fontSize: 12,
              letterSpacing: 0.2,
            ),
          ),
        ),
        Icon(Icons.chevron_right_rounded, size: 18, color: AppColors.brandLine),
      ],
    );
  }

  /// The rounded gradient tile holding the station-kind icon.
  Widget _iconTile(StationStyle style) {
    return Container(
      height: 50,
      width: 50,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [style.color, Color.lerp(style.color, AppColors.brandNavy, 0.35)!],
        ),
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: style.color.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Icon(style.icon, size: 25, color: Colors.white),
    );
  }

  Widget _typeChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: AppTextStyles.label.copyWith(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  /// The favourite star; it pops when it changes.
  Widget _star() {
    if (widget.onToggleFavourite == null) return const SizedBox(width: 10);
    return GestureDetector(
      onTap: widget.onToggleFavourite,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        height: 40,
        width: 40,
        child: Center(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutBack,
            transitionBuilder: (child, animation) =>
                ScaleTransition(scale: animation, child: child),
            child: Icon(
              widget.isFavourite ? Icons.star_rounded : Icons.star_outline_rounded,
              key: ValueKey(widget.isFavourite),
              size: 25,
              color: widget.isFavourite ? AppColors.warning : AppColors.brandLine,
            ),
          ),
        ),
      ),
    );
  }

  /// "19.8553°N, 74.3461°E".
  String _coords(Station data) {
    final lat = '${data.lat.abs().toStringAsFixed(4)}°${data.lat >= 0 ? 'N' : 'S'}';
    final lng = '${data.lng.abs().toStringAsFixed(4)}°${data.lng >= 0 ? 'E' : 'W'}';
    return '$lat, $lng';
  }
}
