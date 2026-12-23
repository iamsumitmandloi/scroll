// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/app_role_cubit.dart';

/// Non-intrusive banner shown when Android lacks default SMS role/permissions
/// or when running in zero-storage Web/iOS demo mode.
class RoleStatusBanner extends StatelessWidget {
  const RoleStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AppRoleCubit, AppRoleState>(
      builder: (context, state) {
        if (state.shouldShowRoleBanner) {
          final theme = Theme.of(context);
          final needsRole = !state.isDefaultSmsApp;
          return Material(
            color: theme.colorScheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.sms_failed_outlined,
                    size: 20,
                    color: theme.colorScheme.onTertiaryContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      needsRole
                          ? 'Set Scroll as your default SMS app to send, organize & track expenses automatically.'
                          : 'Grant SMS permissions to read messages and auto-track expenses.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onTertiaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: () {
                      if (needsRole) {
                        context.read<AppRoleCubit>().requestSmsRole();
                      } else {
                        context.read<AppRoleCubit>().requestSmsPermissions();
                      }
                    },
                    child: Text(
                      needsRole ? 'Set as default SMS app' : 'Grant access',
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dismiss',
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: theme.colorScheme.onTertiaryContainer,
                    ),
                    onPressed: () =>
                        context.read<AppRoleCubit>().dismissBanner(),
                  ),
                ],
              ),
            ),
          );
        }

        if (state.shouldShowDemoBanner) {
          final theme = Theme.of(context);
          return Material(
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Row(
                children: <Widget>[
                  Icon(
                    Icons.science_outlined,
                    size: 18,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Demo Mode · In-memory sample SMS & expense sandbox (zero local storage)',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Dismiss banner',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    onPressed: () =>
                        context.read<AppRoleCubit>().dismissBanner(),
                  ),
                ],
              ),
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}
