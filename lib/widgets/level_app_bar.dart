import 'dart:math';

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'journey_sheet.dart';
import 'sound_button.dart';

/// The bar on every level screen: back, the level's name and the map icon.
/// [kicker] replaces the "LEVEL n" line; [dark] gives a navy bar.
AppBar levelAppBar(
  BuildContext context,
  int level,
  String title, {
  String? kicker,
  bool journey = true,
  bool dark = false,
}) {
  final titles = Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        kicker ?? 'LEVEL $level',
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
      Text(
        title,
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
      ),
    ],
  );
  return AppBar(
    automaticallyImplyLeading: false,
    backgroundColor: dark ? AppColors.primary : null,
    foregroundColor: dark ? AppColors.card : null,
    leadingWidth: 72,
    leading: const Padding(
      padding: EdgeInsets.only(left: 16),
      child: Center(child: SquareBackButton()),
    ),
    titleSpacing: 12,
    title: level == 2 ? _WrappedTitles(titles) : titles,
    actions: [
      const SoundButton(),
      if (journey) const SizedBox(width: 8),
      if (journey) const JourneyButton(),
      const SizedBox(width: 16),
    ],
  );
}

/// Level 2's bar text, which must keep its bridge number readable on a narrow
/// phone: it wraps, then shrinks if the bar is too low for the lines.
class _WrappedTitles extends StatelessWidget {
  const _WrappedTitles(this.titles);

  final Widget titles;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => ConstrainedBox(
      // AppBar does not limit its title to the 72 px bar.
      constraints: const BoxConstraints(maxHeight: 64),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            // Never narrower than "Strengthen", which would break mid-word.
            maxWidth: max(
              box.maxWidth,
              MediaQuery.textScalerOf(context).scale(100),
            ),
          ),
          child: DefaultTextStyle.merge(
            softWrap: true,
            overflow: TextOverflow.clip,
            child: titles,
          ),
        ),
      ),
    ),
  );
}

/// The teal back square used on every screen with a way back.
class SquareBackButton extends StatelessWidget {
  const SquareBackButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton.filled(
    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
    style: IconButton.styleFrom(
      backgroundColor: AppColors.lightTeal,
      foregroundColor: AppColors.ink,
      fixedSize: const Size(48, 48),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    icon: const Icon(Icons.chevron_left, size: 28),
    onPressed: () => Navigator.maybePop(context),
  );
}
