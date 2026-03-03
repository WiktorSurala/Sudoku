// Copyright (C) 2025 Wiktor Surala
// This file is part of Sudoku App.
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program. If not, see <https://www.gnu.org/licenses/>.

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/difficulty.dart';
import '../models/game_statistics.dart';
import '../services/database_service.dart';
import '../services/localization_service.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  Map<Difficulty, DifficultyStats>? _stats;
  StreakData? _streak;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    final stats = <Difficulty, DifficultyStats>{};
    for (final diff in Difficulty.values) {
      stats[diff] = await DatabaseService.getStatsFor(diff);
    }
    final streak = await DatabaseService.getStreak();
    if (mounted) {
      setState(() {
        _stats = stats;
        _streak = streak;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = context.watch<LocalizationService>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('stats_title')),
        centerTitle: true,
      ),
      body: _stats == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Streak
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Icon(Icons.local_fire_department,
                            color: colorScheme.tertiary, size: 32),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.t('stats_daily_streak'),
                                style:
                                    Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.t('stats_current_streak', {
                                  'count': '${_streak?.currentStreak ?? 0}',
                                }),
                              ),
                              Text(
                                l10n.t('stats_best_streak', {
                                  'count': '${_streak?.bestStreak ?? 0}',
                                }),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${_streak?.currentStreak ?? 0}',
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(
                                color: colorScheme.tertiary,
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Statistiken pro Schwierigkeit
                for (final diff in Difficulty.values) ...[
                  _DifficultyCard(
                    difficulty: diff,
                    stats: _stats![diff] ?? DifficultyStats(solved: 0),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
    );
  }
}

class _DifficultyCard extends StatelessWidget {
  final Difficulty difficulty;
  final DifficultyStats stats;

  const _DifficultyCard({
    required this.difficulty,
    required this.stats,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocalizationService>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.t('difficulty_${difficulty.name}'),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                _StatItem(
                  label: l10n.t('stats_solved'),
                  value: '${stats.solved}',
                ),
                _StatItem(
                  label: l10n.t('stats_best_time'),
                  value: stats.bestTimeFormatted,
                ),
                _StatItem(
                  label: l10n.t('stats_avg_time'),
                  value: stats.avgTimeFormatted,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;

  const _StatItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}
