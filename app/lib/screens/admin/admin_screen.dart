import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models.dart';
import '../../state.dart';
import '../../theme.dart';
import '../../widgets/common.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Talaash admin'),
        actions: [
          IconButton(tooltip: 'Sign out', onPressed: () => s.signOut(), icon: const Icon(Icons.logout_rounded)),
        ],
      ),
      body: FutureBuilder(
        key: ValueKey(s.version),
        future: Future.wait([s.repo.stats(), s.repo.academies()]),
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: BallLoader());
          final stats = snap.data![0] as Map<String, int>;
          final academies = snap.data![1] as List<Profile>;
          final pending = academies.where((a) => !a.verified).length;
          return MaxWidth(
            width: 900,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 32), children: [
              Wrap(spacing: 12, runSpacing: 12, children: [
                for (final e in [
                  (Icons.sports_cricket_rounded, 'Players', stats['players'] ?? 0),
                  (Icons.school_rounded, 'Academies', stats['academies'] ?? 0),
                  (Icons.insights_rounded, 'Analyses', stats['analyses'] ?? 0),
                  (Icons.assignment_rounded, 'Trials', stats['trials'] ?? 0),
                ])
                  SizedBox(
                    width: 200,
                    child: AppCard(
                      child: Row(children: [
                        Icon(e.$1, color: Brand.green, size: 30),
                        const SizedBox(width: 12),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('${e.$3}', style: text.headlineSmall),
                          Text(e.$2, style: text.bodySmall),
                        ]),
                      ]),
                    ),
                  ),
              ]),
              SectionTitle('Academies',
                  trailing: pending == 0 ? null : Pill('$pending to verify', color: Brand.ok)),
              Text('Only verified academies show a badge to players. Check their registration before verifying.',
                  style: text.bodySmall),
              const SizedBox(height: 12),
              for (final a in academies) ...[
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    secondary: Avatar(a.initials, color: Brand.blue),
                    title: Text(a.displayName, style: text.titleMedium),
                    subtitle: Text(a.verified ? 'Verified' : 'Waiting for verification', style: text.bodySmall),
                    value: a.verified,
                    onChanged: (v) async {
                      await s.repo.setVerified(a.id, v);
                      s.dataChanged();
                    },
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ]),
          );
        },
      ),
    );
  }
}
