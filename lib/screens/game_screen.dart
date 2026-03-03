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

import '../services/game_service.dart';
import '../services/localization_service.dart';
import '../widgets/number_pad.dart';
import '../widgets/sudoku_grid.dart';
import '../widgets/timer_widget.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;
    final game = context.read<GameService>();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      game.saveGame();
      game.pauseTimer();
    }
  }

  void _showCompletionDialog() {
    final game = context.read<GameService>();
    final l10n = context.read<LocalizationService>();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.emoji_events, size: 48),
        title: Text(l10n.t('game_completed_title')),
        content: Text(
          l10n.t('game_completed_message', {
            'difficulty': l10n.t('difficulty_${game.difficulty.name}'),
            'time': game.formattedTime,
          }),
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text(l10n.t('game_to_menu')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocalizationService>();

    return Consumer<GameService>(
      builder: (context, game, _) {
        if (game.isCompleted && !game.completionShown) {
          game.completionShown = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showCompletionDialog();
          });
        }

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.t('difficulty_${game.difficulty.name}')),
            centerTitle: true,
            leading: BackButton(
              onPressed: () async {
                if (game.hasGame) await game.saveGame();
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
            actions: const [
              TimerWidget(),
              SizedBox(width: 8),
            ],
          ),
          body: _buildBody(game, l10n),
        );
      },
    );
  }

  Widget _buildBody(GameService game, LocalizationService l10n) {
    if (game.isPaused && !game.isCompleted) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.pause_circle_outline,
              size: 64,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(
              l10n.t('game_paused'),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: game.resumeTimer,
              icon: const Icon(Icons.play_arrow),
              label: Text(l10n.t('game_resume')),
            ),
          ],
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Column(
          children: [
            const SizedBox(height: 8),
            const Expanded(child: SudokuGrid()),
            const SizedBox(height: 12),
            if (!game.isCompleted) const NumberPad(),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}
