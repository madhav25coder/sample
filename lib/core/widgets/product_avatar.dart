import 'package:material_ui/material_ui.dart';

import '../../models/warranty.dart';

/// Deterministic tinted avatar showing a brand's initials.
class BrandAvatar extends StatelessWidget {
  const BrandAvatar({
    super.key,
    required this.brand,
    this.size = 50,
    this.icon,
  });

  final String brand;
  final double size;
  final IconData? icon;

  static const List<List<Color>> _palettes = <List<Color>>[
    <Color>[Color(0xFFE3EEFF), Color(0xFF1565C0)],
    <Color>[Color(0xFFE6F7F5), Color(0xFF0F766E)],
    <Color>[Color(0xFFF1EAFE), Color(0xFF6D28D9)],
    <Color>[Color(0xFFFFF1DF), Color(0xFFC2410C)],
    <Color>[Color(0xFFE0F4FE), Color(0xFF0369A1)],
    <Color>[Color(0xFFFDE9F1), Color(0xFFBE185D)],
    <Color>[Color(0xFFEAF5E9), Color(0xFF3F7A2E)],
  ];

  static List<Color> paletteFor(String brand) {
    if (brand.isEmpty) return _palettes.first;
    var hash = 0;
    for (final code in brand.toLowerCase().codeUnits) {
      hash = (hash * 31 + code) & 0x7fffffff;
    }
    return _palettes[hash % _palettes.length];
  }

  static String initialsFor(String brand) {
    final words = brand
        .trim()
        .split(RegExp(r'[\s\-]+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) {
      final word = words.first;
      return word.substring(0, word.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${words.first[0]}${words[1][0]}'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final palette = paletteFor(brand);
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette[0],
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: icon != null
          ? Icon(icon, color: palette[1], size: size * 0.48)
          : Text(
              initialsFor(brand),
              style: TextStyle(
                color: palette[1],
                fontSize: size * 0.34,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
    );
  }
}

/// Maps warranty categories to friendly line icons for quick recognition.
class CategoryVisuals {
  CategoryVisuals._();

  static IconData iconFor(String category) {
    switch (category) {
      case 'Electronics':
        return Icons.tv_rounded;
      case 'Mobile & Tablet':
        return Icons.smartphone_rounded;
      case 'Laptop & Computer':
        return Icons.laptop_mac_rounded;
      case 'Home Appliance':
        return Icons.kitchen_rounded;
      case 'Kitchen Appliance':
        return Icons.soup_kitchen_rounded;
      case 'Furniture':
        return Icons.chair_rounded;
      case 'Vehicle':
        return Icons.directions_car_filled_rounded;
      case 'Clothing & Footwear':
        return Icons.checkroom_rounded;
      case 'Personal Care':
        return Icons.spa_rounded;
      default:
        return Icons.inventory_2_rounded;
    }
  }

  static IconData iconForWarranty(Warranty warranty) =>
      iconFor(warranty.category);
}
