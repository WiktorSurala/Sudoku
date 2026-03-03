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
import '../services/game_service.dart';
import '../services/localization_service.dart';
import '../services/theme_service.dart';
import 'game_screen.dart';
import 'statistics_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _hasSavedGame = false;

  @override
  void initState() {
    super.initState();
    _checkSavedGame();
  }

  Future<void> _checkSavedGame() async {
    final game = context.read<GameService>();
    final has = await game.hasSavedGame();
    if (mounted) setState(() => _hasSavedGame = has);
  }

  void _startGame(Difficulty difficulty) {
    final game = context.read<GameService>();
    game.newGame(difficulty);
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const GameScreen()),
    );
  }

  Future<void> _continueGame() async {
    final game = context.read<GameService>();
    final loaded = await game.loadGame();
    if (loaded && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const GameScreen()),
      );
    }
  }

  void _showLanguagePicker() {
    final l10n = context.read<LocalizationService>();
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final code in LocalizationService.supportedLocales)
              ListTile(
                title: Text(LocalizationService.localeName(code)),
                trailing: code == l10n.locale
                    ? const Icon(Icons.check)
                    : null,
                onTap: () {
                  l10n.setLocale(code);
                  Navigator.of(ctx).pop();
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeService = context.watch<ThemeService>();
    final l10n = context.watch<LocalizationService>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Spacer(flex: 2),
                // Titel
                Text(
                  'Sudoku',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        fontWeight: FontWeight.w300,
                        color: colorScheme.primary,
                      ),
                ),
                const SizedBox(height: 48),

                // Fortsetzen
                if (_hasSavedGame) ...[
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _continueGame,
                      icon: const Icon(Icons.play_arrow),
                      label: Text(l10n.t('home_continue')),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    l10n.t('home_new_game'),
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                  ),
                  const SizedBox(height: 8),
                ],

                // Schwierigkeitsgrade
                for (final diff in Difficulty.values) ...[
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _startGame(diff),
                      child: Text(l10n.t('difficulty_${diff.name}')),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],

                const Spacer(flex: 3),

                // Untere Leiste
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const StatisticsScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.bar_chart),
                      tooltip: l10n.t('home_statistics_tooltip'),
                    ),
                    const SizedBox(width: 16),
                    IconButton(
                      onPressed: themeService.toggle,
                      icon: Icon(themeService.icon),
                      tooltip: l10n.t('theme_${themeService.mode.name}'),
                    ),
                    const SizedBox(width: 16),
                    IconButton(
                      onPressed: _showLanguagePicker,
                      icon: const Icon(Icons.language),
                      tooltip: LocalizationService.localeName(l10n.locale),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
