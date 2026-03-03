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

class NumberPad extends StatelessWidget {
  const NumberPad({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.watch<LocalizationService>();

    return Consumer<GameService>(
      builder: (context, game, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Aktions-Leiste
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _ActionButton(
                    icon: Icons.undo,
                    label: l10n.t('pad_undo'),
                    onPressed: game.canUndo ? game.undo : null,
                  ),
                  _ActionButton(
                    icon: Icons.redo,
                    label: l10n.t('pad_redo'),
                    onPressed: game.canRedo ? game.redo : null,
                  ),
                  _ActionButton(
                    icon: Icons.backspace_outlined,
                    label: l10n.t('pad_clear'),
                    onPressed: game.clearCell,
                  ),
                  _ActionButton(
                    icon: game.isNotesMode
                        ? Icons.edit_note
                        : Icons.edit_note_outlined,
                    label: l10n.t('pad_notes'),
                    onPressed: game.toggleNotesMode,
                    isActive: game.isNotesMode,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Zahlen 1-9
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(
                children: List.generate(9, (i) {
                  final number = i + 1;
                  final count = game.countNumber(number);
                  final isComplete = count >= 9;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: _NumberButton(
                        number: number,
                        isComplete: isComplete,
                        onPressed: isComplete
                            ? null
                            : () => game.enterNumber(number),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool isActive;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.onPressed,
    this.isActive = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(icon),
          onPressed: onPressed,
          style: isActive
              ? IconButton.styleFrom(
                  backgroundColor: colorScheme.primaryContainer,
                )
              : null,
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _NumberButton extends StatelessWidget {
  final int number;
  final bool isComplete;
  final VoidCallback? onPressed;

  const _NumberButton({
    required this.number,
    required this.isComplete,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AspectRatio(
      aspectRatio: 0.75,
      child: FilledButton.tonal(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        child: Text(
          '$number',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: isComplete
                ? colorScheme.onSurface.withValues(alpha: 0.3)
                : colorScheme.onSecondaryContainer,
          ),
        ),
      ),
    );
  }
}
