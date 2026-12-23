// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// Deterministic vibrant circular avatar for business sender IDs and personal contacts.
class SenderAvatar extends StatelessWidget {
  const SenderAvatar({
    super.key,
    required this.address,
    this.contactName,
    this.radius,
    this.isSelected = false,
  });

  final String address;
  final String? contactName;
  final double? radius;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final effectiveRadius = radius ?? context.densityTheme.avatarRadius;
    final style = AppTheme.avatarStyleFor(
      address,
      contactName: contactName,
      brightness: theme.brightness,
    );

    if (isSelected) {
      return CircleAvatar(
        radius: effectiveRadius,
        backgroundColor: theme.colorScheme.primary,
        foregroundColor: theme.colorScheme.onPrimary,
        child: Icon(Icons.check_rounded, size: effectiveRadius * 1.05),
      );
    }

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        CircleAvatar(
          radius: effectiveRadius,
          backgroundColor: style.backgroundColor,
          foregroundColor: style.foregroundColor,
          child: Text(
            style.initials,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: effectiveRadius * 0.72,
              letterSpacing: 0.3,
            ),
          ),
        ),
        if (style.isBusiness)
          Positioned(
            right: -2,
            bottom: -2,
            child: Container(
              width: effectiveRadius * 0.62,
              height: effectiveRadius * 0.62,
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                shape: BoxShape.circle,
              ),
              padding: const EdgeInsets.all(1.5),
              child: Container(
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.verified_rounded,
                  size: effectiveRadius * 0.42,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
