import 'package:flutter/material.dart';
import '../config/active_config.dart';
import '../config/app_config.dart';
import '../core/favourites_store.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_text_styles.dart';
import '../models/api_result.dart';
import '../models/station.dart';
import '../services/stations_service.dart';
import '../widgets/app_search_field.dart';
import '../widgets/brand_filter_chip.dart';
import '../widgets/empty_state.dart';
import '../widgets/fade_slide_in.dart';
import '../widgets/page_hero.dart';
import '../widgets/skeleton_box.dart';
import '../widgets/station_card.dart';
import 'rtdas_detail_screen.dart';

/// The Stations screen: the real station roster from the backend, with a
/// search box and filters by station type and favourites. Favourites are
/// grouped at the top of the list. The header is the same connected navy block
/// as the Home screen, with the search box floating over its lower edge.
class StationsScreen extends StatefulWidget {
  const StationsScreen({super.key});

  @override
  State<StationsScreen> createState() => _StationsScreenState();
}

class _StationsScreenState extends State<StationsScreen> {
  late Future<ApiResult> _future;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scroll = ScrollController();

  String _query = '';
  String? _typeFilter; // null = all types
  bool _favOnly = false; // show only favourites

  @override
  void initState() {
    super.initState();
    _future = fetchStations();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// After a search or filter change, start the list from the top again.
  void _jumpToTop() {
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _reload() {
    setState(() => _future = fetchStations());
  }

  /// Reloads the roster and waits for it (used by pull-to-refresh).
  Future<void> _refresh() async {
    final next = fetchStations();
    setState(() => _future = next);
    await next;
  }

  void _openStation(Station s) {
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => RtdasDetailScreen(
        stationId: s.id,
        stationName: s.name,
        stationType: s.type,
        project: s.project,
        lat: s.lat,
        lng: s.lng,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final texts = activeConfig.stations;
    return FutureBuilder<ApiResult>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _skeleton(texts);
        }
        final result = snapshot.data;
        if (result == null || !result.ok) {
          return _withHero(
            texts,
            EmptyState(
              icon: Icons.cloud_off_rounded,
              title: texts.loadError,
              message: result?.error ?? '',
              actionLabel: texts.retry,
              onAction: _reload,
            ),
          );
        }
        final stations = parseStations(result.data);
        if (stations.isEmpty) {
          return _withHero(
            texts,
            EmptyState(
              icon: Icons.sensors_off_rounded,
              title: texts.emptyTitle,
              message: texts.emptyMessage,
            ),
          );
        }
        return _content(stations);
      },
    );
  }

  /// The header with a message under it (used for errors and "nothing here").
  Widget _withHero(StationsTexts texts, Widget body) {
    return Column(
      children: [
        PageHero(title: texts.title),
        Expanded(child: body),
      ],
    );
  }

  // --- Loading placeholders --------------------------------------------------

  Widget _skeleton(StationsTexts texts) {
    return ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      children: [
        PageHero(
          title: texts.title,
          overlap: const SkeletonBox(height: 52, radius: 16),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Row(
            children: [
              SkeletonBox(width: 110, height: 38, radius: 999),
              SizedBox(width: 8),
              SkeletonBox(width: 70, height: 38, radius: 999),
              SizedBox(width: 8),
              SkeletonBox(width: 90, height: 38, radius: 999),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: Column(
            children: [
              SkeletonBox(height: 92, radius: 20),
              SizedBox(height: 12),
              SkeletonBox(height: 92, radius: 20),
              SizedBox(height: 12),
              SkeletonBox(height: 92, radius: 20),
            ],
          ),
        ),
      ],
    );
  }

  // --- Loaded content --------------------------------------------------------

  Widget _content(List<Station> stations) {
    final texts = activeConfig.stations;

    // How many stations there are of each type (biggest group first).
    final counts = <String, int>{};
    for (final s in stations) {
      if (s.type.isNotEmpty) counts[s.type] = (counts[s.type] ?? 0) + 1;
    }
    final types = counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));

    // Apply the search box and the type filter.
    final query = _query.trim().toLowerCase();
    final matching = [
      for (final s in stations)
        if ((_typeFilter == null || s.type == _typeFilter) &&
            (query.isEmpty || _matches(s, query)))
          s,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHero(
          title: texts.title,
          subtitle: '${stations.length} ${texts.countSuffix}',
          overlap: AppSearchField(
            controller: _searchController,
            hint: texts.searchHint,
            onChanged: (value) {
              setState(() => _query = value);
              _jumpToTop();
            },
          ),
        ),
        const SizedBox(height: 14),
        _filterRow(texts, counts, types, stations.length),
        const SizedBox(height: 4),
        Expanded(
          child: ListenableBuilder(
            listenable: FavouritesStore.instance,
            builder: (context, _) => _list(matching, stations.length),
          ),
        ),
      ],
    );
  }

  bool _matches(Station s, String query) {
    return s.name.toLowerCase().contains(query) ||
        s.id.toLowerCase().contains(query) ||
        s.type.toLowerCase().contains(query) ||
        s.project.toLowerCase().contains(query);
  }

  /// The scrolling row of filter chips: Favourites, All, then each type.
  Widget _filterRow(StationsTexts texts, Map<String, int> counts,
      List<String> types, int total) {
    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
        clipBehavior: Clip.none,
        children: [
          ListenableBuilder(
            listenable: FavouritesStore.instance,
            builder: (context, _) => BrandFilterChip(
              label: texts.favouritesLabel,
              icon: Icons.star_rounded,
              accent: AppColors.warning,
              count: FavouritesStore.instance.ids.length,
              selected: _favOnly,
              onTap: () {
                setState(() => _favOnly = !_favOnly);
                _jumpToTop();
              },
            ),
          ),
          const SizedBox(width: 8),
          BrandFilterChip(
            label: texts.filterAll,
            count: total,
            selected: _typeFilter == null,
            onTap: () {
              setState(() => _typeFilter = null);
              _jumpToTop();
            },
          ),
          for (final t in types) ...[
            const SizedBox(width: 8),
            BrandFilterChip(
              label: t,
              count: counts[t],
              selected: _typeFilter == t,
              onTap: () {
                setState(() => _typeFilter = _typeFilter == t ? null : t);
                _jumpToTop();
              },
            ),
          ],
        ],
      ),
    );
  }

  /// The list itself: favourites first (with small headings), then the rest.
  Widget _list(List<Station> matching, int total) {
    final texts = activeConfig.stations;
    final fav = FavouritesStore.instance;

    final favs = [for (final s in matching) if (fav.isFavourite(s.id)) s];
    final rest = [for (final s in matching) if (!fav.isFavourite(s.id)) s];

    // What to show, in order. A String is a small heading.
    final List<Object> items;
    if (_favOnly) {
      items = [...favs];
    } else if (favs.isNotEmpty) {
      items = [
        texts.favouritesSection,
        ...favs,
        if (rest.isNotEmpty) texts.allSection,
        ...rest,
      ];
    } else {
      items = [...rest];
    }

    if (items.isEmpty) {
      return EmptyState(
        icon: _favOnly ? Icons.star_outline_rounded : Icons.search_off_rounded,
        color: _favOnly ? AppColors.warning : AppColors.brandBlue,
        title: _favOnly ? texts.favouritesSection : texts.emptyTitle,
        message: _favOnly ? texts.noFavourites : texts.emptyMessage,
      );
    }

    final shown = favs.length + (_favOnly ? 0 : rest.length);
    final summary = texts.showingOf
        .replaceFirst('{shown}', '$shown')
        .replaceFirst('{total}', '$total');

    return RefreshIndicator(
      color: AppColors.brandBlue,
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scroll,
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        // +1 for the "Showing N of M" line at the very top.
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) return _summaryLine(summary);
          final item = items[index - 1];
          if (item is String) return _sectionHeading(item);
          final station = item as Station;
          return _stationRow(station, index - 1, fav);
        },
      ),
    );
  }

  Widget _stationRow(Station station, int position, FavouritesStore fav) {
    final card = Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: StationCard(
        station,
        onTap: () => _openStation(station),
        isFavourite: fav.isFavourite(station.id),
        onToggleFavourite: () => fav.toggle(station.id),
      ),
    );
    // Only the first few cards animate in, so scrolling stays smooth.
    if (position >= 8) return card;
    return FadeSlideIn(
      key: ValueKey(station.id),
      delay: Duration(milliseconds: 45 * position),
      offsetY: 16,
      child: card,
    );
  }

  Widget _summaryLine(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 2),
      child: Text(
        text,
        style: AppTextStyles.label.copyWith(
          color: AppColors.brandInkSoft,
          fontSize: 12,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _sectionHeading(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 10, left: 2),
      child: Text(
        text.toUpperCase(),
        style: AppTextStyles.label.copyWith(
          color: AppColors.brandInk,
          fontWeight: FontWeight.w700,
          fontSize: 11.5,
          letterSpacing: 1.4,
        ),
      ),
    );
  }
}
