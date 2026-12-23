import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/repositories/sms_repository.dart';

/// State describing Android default-SMS role, runtime permissions, and demo mode.
class AppRoleState extends Equatable {
  const AppRoleState({
    this.isDefaultSmsApp = false,
    this.hasSmsPermissions = false,
    this.isWebOrNonAndroid = false,
    this.isSettingsDemoMode = false,
    this.isBannerDismissed = false,
    this.isLoading = true,
    this.error,
  });

  final bool isDefaultSmsApp;
  final bool hasSmsPermissions;
  final bool isWebOrNonAndroid;
  final bool isSettingsDemoMode;
  final bool isBannerDismissed;
  final bool isLoading;
  final String? error;

  /// True when running in zero-storage Web/iOS mode or explicit demo mode.
  bool get isDemoMode => isWebOrNonAndroid || isSettingsDemoMode;

  /// True when running on Android and missing default SMS role or permissions.
  bool get shouldShowRoleBanner =>
      !isLoading &&
      !isDemoMode &&
      (!isDefaultSmsApp || !hasSmsPermissions) &&
      !isBannerDismissed;

  /// True when running in Demo mode and user hasn't dismissed the info banner.
  bool get shouldShowDemoBanner =>
      !isLoading && isDemoMode && !isBannerDismissed;

  AppRoleState copyWith({
    bool? isDefaultSmsApp,
    bool? hasSmsPermissions,
    bool? isWebOrNonAndroid,
    bool? isSettingsDemoMode,
    bool? isBannerDismissed,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return AppRoleState(
      isDefaultSmsApp: isDefaultSmsApp ?? this.isDefaultSmsApp,
      hasSmsPermissions: hasSmsPermissions ?? this.hasSmsPermissions,
      isWebOrNonAndroid: isWebOrNonAndroid ?? this.isWebOrNonAndroid,
      isSettingsDemoMode: isSettingsDemoMode ?? this.isSettingsDemoMode,
      isBannerDismissed: isBannerDismissed ?? this.isBannerDismissed,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isDefaultSmsApp,
        hasSmsPermissions,
        isWebOrNonAndroid,
        isSettingsDemoMode,
        isBannerDismissed,
        isLoading,
        error,
      ];
}

/// Tracks default SMS handler status, permissions, OS role changes, and Web/demo mode state.
class AppRoleCubit extends Cubit<AppRoleState> {
  AppRoleCubit(
    this._smsRepository, {
    bool? isWebOrNonAndroidOverride,
  })  : _isWebOrNonAndroid = isWebOrNonAndroidOverride ??
            (kIsWeb || defaultTargetPlatform != TargetPlatform.android),
        super(
          AppRoleState(
            isWebOrNonAndroid: isWebOrNonAndroidOverride ??
                (kIsWeb || defaultTargetPlatform != TargetPlatform.android),
          ),
        );

  final SmsRepository _smsRepository;
  final bool _isWebOrNonAndroid;
  StreamSubscription<bool>? _roleSub;

  void _ensureWatchingRole() {
    if (_roleSub != null) return;
    _roleSub = _smsRepository.watchRoleChanged().listen(
      (isDefault) {
        unawaited(_handleExternalRoleChanged(isDefault));
      },
      onError: (_) {
        // Non-fatal: keep polling via explicit checkRoleAndPermissions.
      },
    );
  }

  Future<void> _handleExternalRoleChanged(bool isDefault) async {
    if (isClosed) return;
    var hasPerms = state.hasSmsPermissions;
    try {
      hasPerms = await _smsRepository.hasSmsPermissions();
    } catch (_) {
      // Keep last known permission state if platform check fails.
    }
    if (isClosed) return;
    emit(
      state.copyWith(
        isDefaultSmsApp: isDefault,
        hasSmsPermissions: hasPerms,
        isLoading: false,
      ),
    );
  }

  /// Checks current default SMS role and permissions from the repository and
  /// subscribes to OS default-SMS role changes.
  Future<void> checkRoleAndPermissions({bool? settingsDemoMode}) async {
    _ensureWatchingRole();
    emit(
      state.copyWith(
        isLoading: true,
        isWebOrNonAndroid: _isWebOrNonAndroid,
        isSettingsDemoMode: settingsDemoMode ?? state.isSettingsDemoMode,
        clearError: true,
      ),
    );
    try {
      final isDefault = await _smsRepository.isDefaultSmsApp();
      final hasPerms = await _smsRepository.hasSmsPermissions();
      if (isClosed) return;
      emit(
        state.copyWith(
          isDefaultSmsApp: isDefault,
          hasSmsPermissions: hasPerms,
          isLoading: false,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          error: 'Could not check SMS permissions: $e',
        ),
      );
    }
  }

  /// Requests OS default SMS handler role (and SMS permissions if needed).
  Future<void> requestSmsRole() async {
    _ensureWatchingRole();
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      var grantedRole = await _smsRepository.requestDefaultSmsRole();
      var hasPerms = await _smsRepository.hasSmsPermissions();
      if (!hasPerms) {
        hasPerms = await _smsRepository.requestSmsPermissions();
      }
      if (!grantedRole) {
        grantedRole = await _smsRepository.isDefaultSmsApp();
      }
      if (isClosed) return;
      emit(
        state.copyWith(
          isDefaultSmsApp: grantedRole,
          hasSmsPermissions: hasPerms,
          isLoading: false,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          error: 'Failed to request default SMS role: $e',
        ),
      );
    }
  }

  /// Requests runtime SMS/Contacts/Phone permissions.
  Future<void> requestSmsPermissions() async {
    _ensureWatchingRole();
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final granted = await _smsRepository.requestSmsPermissions();
      final isDefault = await _smsRepository.isDefaultSmsApp();
      if (isClosed) return;
      emit(
        state.copyWith(
          hasSmsPermissions: granted,
          isDefaultSmsApp: isDefault,
          isLoading: false,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          error: 'Failed to request SMS permissions: $e',
        ),
      );
    }
  }

  /// Syncs the user-toggled demo mode flag from [AppSettings].
  void syncSettingsDemoMode(bool isDemoMode) {
    if (state.isSettingsDemoMode == isDemoMode) return;
    emit(state.copyWith(isSettingsDemoMode: isDemoMode));
  }

  /// Hides the role/demo banner for the active session.
  void dismissBanner() {
    emit(state.copyWith(isBannerDismissed: true));
  }

  @override
  Future<void> close() async {
    unawaited(_roleSub?.cancel());
    return super.close();
  }
}
