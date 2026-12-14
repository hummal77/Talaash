import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../config.dart';
import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';
import '../player/player_shell.dart' show trialStatusColor;
import '../player/result_screen.dart';
import 'player_detail.dart';

class AcademyShell extends StatefulWidget {
  const AcademyShell({super.key});
  @override
  State<AcademyShell> createState() => _AcademyShellState();
}

class _AcademyShellState extends State<AcademyShell> {
  int _tab = 0;

  static const _dest = [
    (Icons.search_rounded, 'Discover'),
    (Icons.map_rounded, 'Talent map'),
    (Icons.star_rounded, 'Shortlist'),
    (Icons.assignment_turned_in_rounded, 'Trials'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pages = const [DiscoverPage(), TalentMapPage(), DiscoverPage(shortlistOnly: true), AcademyTrialsPage()];
    final body = IndexedStack(index: _tab, children: pages);
    if (wide) {
      return Scaffold(
        body: Row(children: [
          NavigationRail(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            labelType: NavigationRailLabelType.all,
            backgroundColor: Brand.card,
            indicatorColor: Brand.greenSoft,
            leading: Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Column(children: [
                Avatar(s.me!.initials, color: Brand.blue),
                const SizedBox(height: 6),
                const Text('Talaash', style: TextStyle(fontWeight: FontWeight.w800, color: Brand.green)),
              ]),
            ),
            trailing: Padding(
              padding: const EdgeInsets.only(top: 24),
              child: IconButton(
                  tooltip: 'Sign out', onPressed: () => s.signOut(), icon: const Icon(Icons.logout_rounded)),
            ),
            destinations: [
              for (final d in _dest) NavigationRailDestination(icon: Icon(d.$1), label: Text(d.$2)),
            ],
          ),
          const VerticalDivider(width: 1, color: Brand.line),
          Expanded(child: SafeArea(child: body)),
        ]),
      );
    }
    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        backgroundColor: Brand.card,
        indicatorColor: Brand.greenSoft,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: [for (final d in _dest) NavigationDestination(icon: Icon(d.$1), label: d.$2)],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final String subtitle;
  const _Header(this.title, this.subtitle);
  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final me = s.me!;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 2),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        if (s.repo.isDemo) const Padding(padding: EdgeInsets.only(right: 8), child: Pill('Demo', color: Brand.ok)),
        if (!wide)
          PopupMenuButton<String>(
            tooltip: me.displayName,
            onSelected: (v) => s.signOut(),
            itemBuilder: (_) => [
              PopupMenuItem(enabled: false, child: Text(me.displayName)),
              const PopupMenuItem(value: 'out', child: Text('Sign out')),
            ],
            child: Avatar(me.initials, size: 40, color: Brand.blue),
          ),
      ]),
    );
  }
}

class DiscoverPage extends StatefulWidget {
  final bool shortlistOnly;
  const DiscoverPage({super.key, this.shortlistOnly = false});
  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  String _query = '';
  int _minScore = 0;
  bool _under19 = false;
  String? _district;

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return FutureBuilder(
      key: ValueKey(s.version),
      future: Future.wait([s.repo.players(), s.repo.shortlist()]),
      builder: (context, snap) {
        final all = (snap.data?[0] as List<Profile>?) ?? const <Profile>[];
        final starred = (snap.data?[1] as Set<String>?) ?? <String>{};
        final q = _query.toLowerCase();
        final list = all.where((p) {
          if (widget.shortlistOnly && !starred.contains(p.id)) return false;
          if ((p.bestScore ?? 0) < _minScore) return false;
          if (_under19 && (p.age ?? 99) > 19) return false;
          if (_district != null && p.district != _district) return false;
          if (q.isNotEmpty && !'${p.fullName} ${p.district}'.toLowerCase().contains(q)) return false;
          return true;
        }).toList();
        final width = MediaQuery.sizeOf(context).width;
        final cols = width >= 1300 ? 4 : (width >= 1000 ? 3 : (width >= 640 ? 2 : 1));
        return CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: _Header(widget.shortlistOnly ? 'Shortlist' : 'Discover talent',
                widget.shortlistOnly ? 'Players you starred' : '${all.length} scored players across Pakistan'),
          ),
          if (!widget.shortlistOnly)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  TextField(
                    decoration: field('Search by name or district', icon: Icons.search_rounded),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: [
                      for (final m in const [0, 60, 70, 85]) ...[
                        ChoiceChip(
                          label: Text(m == 0 ? 'All scores' : '$m+'),
                          selected: _minScore == m,
                          onSelected: (_) => setState(() => _minScore = m),
                        ),
                        const SizedBox(width: 8),
                      ],
                      FilterChip(
                        label: const Text('Under 19'),
                        selected: _under19,
                        onSelected: (v) => setState(() => _under19 = v),
                      ),
                      const SizedBox(width: 8),
                      PopupMenuButton<String>(
                        onSelected: (v) => setState(() => _district = v.isEmpty ? null : v),
                        itemBuilder: (_) => [
                          const PopupMenuItem(value: '', child: Text('All districts')),
                          for (final d in districts) PopupMenuItem(value: d.name, child: Text(d.name)),
                        ],
                        child: Chip(
                          avatar: const Icon(Icons.location_on_rounded, size: 18),
                          label: Text(_district ?? 'Any district'),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),
            ),
          if (snap.connectionState == ConnectionState.waiting && all.isEmpty)
            const SliverFillRemaining(child: Center(child: BallLoader()))
          else if (list.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: EmptyState(
                icon: widget.shortlistOnly ? Icons.star_outline_rounded : Icons.person_search_rounded,
                title: widget.shortlistOnly ? 'No starred players yet' : 'No players match',
                message: widget.shortlistOnly
                    ? 'Tap the star on any player to keep them here.'
                    : 'Try a lower score filter or another district.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              sliver: SliverGrid(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  mainAxisExtent: 118,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, i) => PlayerCard(player: list[i], starred: starred.contains(list[i].id)),
                  childCount: list.length,
                ),
              ),
            ),
        ]);
      },
    );
  }
}

class PlayerCard extends StatelessWidget {
  final Profile player;
  final bool starred;
  const PlayerCard({super.key, required this.player, required this.starred});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppState>();
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => openPlayer(context, player),
      child: Row(children: [
        ScoreRing(score: player.bestScore, size: 72, stroke: 7, animate: false),
        const SizedBox(width: 14),
        Expanded(
          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(player.fullName, style: text.titleMedium, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text('${player.age ?? '–'} yrs · ${player.district ?? ''}', style: text.bodySmall, maxLines: 1),
            const SizedBox(height: 8),
            TierPill(player.bestScore),
          ]),
        ),
        IconButton(
          tooltip: starred ? 'Remove from shortlist' : 'Add to shortlist',
          icon: Icon(starred ? Icons.star_rounded : Icons.star_outline_rounded,
              color: starred ? Brand.gold : Brand.muted, size: 28),
          onPressed: () async {
            await s.repo.setShortlisted(player.id, !starred);
            s.dataChanged();
          },
        ),
      ]),
    );
  }
}

void openPlayer(BuildContext context, Profile p) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => PlayerDetailScreen(player: p)));

class TalentMapPage extends StatelessWidget {
  const TalentMapPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    return FutureBuilder<List<Profile>>(
      key: ValueKey(s.version),
      future: s.repo.players(),
      builder: (context, snap) {
        final players = (snap.data ?? const <Profile>[]).where((p) => p.lat != null && p.lng != null).toList();
        return Column(children: [
          const _Header('Talent map', 'Where the talent is. Tap a circle to see the player.'),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: Stack(children: [
                  FlutterMap(
                    options: MapOptions(
                      initialCenter: LatLng(30.4, 70.6),
                      initialZoom: 5.6,
                      minZoom: 4,
                      maxZoom: 12,
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'pk.talaash.app',
                      ),
                      MarkerLayer(markers: [
                        for (final p in players)
                          Marker(
                            point: LatLng(p.lat!, p.lng!),
                            width: 44,
                            height: 44,
                            child: GestureDetector(
                              onTap: () => _preview(context, p),
                              child: Container(
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: Brand.forScore(p.bestScore),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Brand.bg, width: 3),
                                  boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 6)],
                                ),
                                child: Text('${p.bestScore ?? ''}',
                                    style: const TextStyle(color: Brand.onAccent, fontWeight: FontWeight.w800, fontSize: 13)),
                              ),
                            ),
                          ),
                      ]),
                      RichAttributionWidget(attributions: [TextSourceAttribution('OpenStreetMap contributors')]),
                    ],
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: Brand.card, borderRadius: BorderRadius.circular(14)),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        for (final t in const [(90, 'Exceptional 85+'), (75, 'High potential 70+'), (60, 'Promising 55+'), (40, 'Developing')])
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Row(mainAxisSize: MainAxisSize.min, children: [
                              Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(color: Brand.forScore(t.$1), shape: BoxShape.circle)),
                              const SizedBox(width: 8),
                              Text(t.$2, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                            ]),
                          ),
                      ]),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ]);
      },
    );
  }

  void _preview(BuildContext context, Profile p) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      backgroundColor: Brand.card,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              ScoreRing(score: p.bestScore, size: 80, stroke: 8, animate: false),
              const SizedBox(width: 16),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(p.fullName, style: Theme.of(context).textTheme.titleLarge),
                  Text('${p.age ?? '–'} yrs · ${p.district ?? ''}', style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(height: 8),
                  TierPill(p.bestScore),
                ]),
              ),
            ]),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  openPlayer(context, p);
                },
                child: const Text('View full profile'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class AcademyTrialsPage extends StatelessWidget {
  const AcademyTrialsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final text = Theme.of(context).textTheme;
    return FutureBuilder<List<Trial>>(
      key: ValueKey(s.version),
      future: s.repo.sentTrials(),
      builder: (context, snap) {
        final trials = snap.data ?? const <Trial>[];
        return ListView(padding: const EdgeInsets.only(bottom: 32), children: [
          const _Header('Trials', 'Invite players to bowl a drill from home, then review it here.'),
          if (snap.connectionState == ConnectionState.waiting && trials.isEmpty)
            const Padding(padding: EdgeInsets.all(40), child: Center(child: BallLoader()))
          else if (trials.isEmpty)
            const EmptyState(
              icon: Icons.assignment_rounded,
              title: 'No trials yet',
              message: 'Open a player and tap “Invite to trial”.',
            )
          else
            for (final t in trials)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: MaxWidth(
                  width: 900,
                  child: AppCard(
                    onTap: t.player == null ? null : () => openPlayer(context, t.player!),
                    child: Row(children: [
                      Avatar(t.player?.initials ?? '?'),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(t.player?.fullName ?? 'Player', style: text.titleMedium),
                          const SizedBox(height: 2),
                          Text(t.drill, style: text.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 8),
                          Pill(_label(t.status), color: trialStatusColor(t.status)),
                        ]),
                      ),
                      if (t.status == 'submitted' && t.analysisId != null)
                        FilledButton(
                          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                          onPressed: () => _review(context, t),
                          child: const Text('Review'),
                        ),
                    ]),
                  ),
                ),
              ),
        ]);
      },
    );
  }

  String _label(String s) => switch (s) {
        'invited' => 'Waiting for player',
        'accepted' => 'Accepted, recording',
        'submitted' => 'Video submitted',
        'reviewed' => 'Reviewed',
        'declined' => 'Declined',
        _ => s,
      };

  Future<void> _review(BuildContext context, Trial t) async {
    final s = context.read<AppState>();
    final a = await s.repo.analysis(t.analysisId!);
    if (a == null || !context.mounted) return;
    await Navigator.push(
        context, MaterialPageRoute(builder: (_) => ResultScreen(analysis: a, playerName: t.player?.fullName)));
    if (!context.mounted) return;
    final c = TextEditingController();
    final feedback = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Send feedback'),
        content: TextField(
          controller: c,
          maxLines: 4,
          decoration: field('e.g. Great pace. Come to our camp on Saturday.'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Later')),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Send'),
          ),
        ],
      ),
    );
    if (feedback == null || feedback.isEmpty) return;
    await s.repo.reviewTrial(t, feedback);
    s.dataChanged();
    if (context.mounted) toast(context, 'Feedback sent to ${t.player?.firstName ?? 'the player'}');
  }
}
