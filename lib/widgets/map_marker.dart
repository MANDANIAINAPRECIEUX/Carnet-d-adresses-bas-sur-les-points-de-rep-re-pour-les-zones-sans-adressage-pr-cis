import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';

/// Marqueur lisible sur plan comme sur satellite : pastille blanche, icône
/// colorée et ombre très légère.
class AppMapMarker extends StatelessWidget {
  const AppMapMarker({
    super.key,
    required this.icon,
    required this.color,
    this.size = 30,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.darkNavy.withValues(alpha: 0.18),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: color, size: size),
    );
  }
}

/// Marqueur numéroté d'un repère traversé : pastille colorée entourée d'un
/// liseré blanc, lisible sur le plan comme sur l'image satellite.
class AppNumberedMapMarker extends StatelessWidget {
  const AppNumberedMapMarker({
    super.key,
    required this.number,
    required this.color,
    this.size = 30,
  });

  final int number;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: AppColors.darkNavy.withValues(alpha: 0.22),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 1),
        ),
        alignment: Alignment.center,
        child: Text(
          '$number',
          maxLines: 1,
          style: TextStyle(
            color: Colors.white,
            fontSize: number > 99 ? 9 : (number > 9 ? 11 : 12),
            fontWeight: FontWeight.w700,
            height: 1,
          ),
        ),
      ),
    );
  }
}
