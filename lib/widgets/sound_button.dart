import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../progress/sound_settings.dart';
import '../theme/app_theme.dart';

/// Turns the song and montage music on or off.
class SoundButton extends StatelessWidget {
  const SoundButton({super.key});

  @override
  Widget build(BuildContext context) {
    final sound = context.watch<SoundSettings>();
    return IconButton.outlined(
      icon: Icon(sound.on ? Icons.volume_up : Icons.volume_off),
      tooltip: sound.on ? 'Sound on' : 'Sound off',
      style: IconButton.styleFrom(
        backgroundColor: AppColors.card,
        foregroundColor: AppColors.ink,
        fixedSize: const Size(48, 48),
        side: const BorderSide(color: AppColors.ink, width: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      onPressed: sound.toggle,
    );
  }
}
