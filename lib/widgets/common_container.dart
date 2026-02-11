import 'dart:ui';
import 'package:flutter/material.dart';

class CommonWidgets {
  /// Builds a glass-morphism badge with border option
  /// Used in Recording Details, Music Folders, and My Folders screens
  static Widget buildBadge(
    String text,
    Color color, {
    bool border = false,
    double fontSize = 11,
    BorderRadius? borderRadius,
  }) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: borderRadius ?? BorderRadius.circular(16),
            border: border
                ? Border.all(color: color.withOpacity(0.3), width: 1)
                : null,
          ),
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: fontSize,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  /// Builds a glass-morphism badge with rectangular shape (for music folders)
  /// Smaller version with rounded corners
  static Widget buildGlassBadge(
    String text,
    Color color, {
    bool withBorder = true,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: color.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
            border: withBorder
                ? Border.all(color: color.withOpacity(0.3), width: 1)
                : null,
          ),
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  /// Builds a simple text badge with dark background
  static Widget buildTextBadge(
    String text, {
    Color backgroundColor = const Color(0xFF1A1A1A),
    Color textColor = Colors.white,
    double fontSize = 11,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  /// Builds a cost badge with dollar icon
  static Widget buildCostBadge(
    String cost, {
    Color backgroundColor = const Color(0xFF1A1A1A),
    Color textColor = Colors.white,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.attach_money, color: textColor, size: 12),
          Text(
            cost,
            style: TextStyle(
              color: textColor,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a status item with icon and label
  static Widget buildStatusItem(
    IconData icon,
    String label,
    Color color, {
    double iconSize = 14,
    double fontSize = 11,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color, size: iconSize),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
