import 'package:material_ui/material_ui.dart';

import 'cattle_filter_chip_strip.dart';

/// Shared Sri Lankan cattle breed categories used across Home and Explore.
class CattleBreedCatalog {
  const CattleBreedCatalog._();

  static const List<CattleCategoryChipData> items = [
    CattleCategoryChipData(label: 'All', icon: Icons.apps_rounded),
    CattleCategoryChipData(
      label: 'Jersey Cross',
      icon: Icons.water_drop_outlined,
    ),
    CattleCategoryChipData(
      label: 'Friesian Cross',
      icon: Icons.verified_outlined,
    ),
    CattleCategoryChipData(label: 'Sahiwal', icon: Icons.wb_sunny_outlined),
    CattleCategoryChipData(label: 'Ayrshire', icon: Icons.grass_rounded),
    CattleCategoryChipData(label: 'Red Sindhi', icon: Icons.eco_outlined),
    CattleCategoryChipData(label: 'Local Cross', icon: Icons.pets_outlined),
  ];
}
