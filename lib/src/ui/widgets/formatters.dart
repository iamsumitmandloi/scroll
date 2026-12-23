// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../domain/entities/expense_entities.dart';
import '../../domain/entities/sms_entities.dart';

/// Shared UI formatting and icon-mapping helpers (Web-safe, zero dart:io).
abstract final class AppFormatters {
  static final DateFormat _time12 = DateFormat('h:mm a');
  static final DateFormat _dayMonth = DateFormat('dd MMM');
  static final DateFormat _shortDate = DateFormat('dd/MM/yy');
  static final DateFormat _fullDivider = DateFormat('EEE, dd MMM yyyy');
  static final DateFormat _monthYear = DateFormat('MMMM yyyy');
  static final DateFormat _dateTimeCompact = DateFormat('dd MMM, h:mm a');

  static String formatThreadTime(DateTime dateTime, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final local = dateTime.toLocal();
    final localRef = ref.toLocal();
    final today = DateTime(localRef.year, localRef.month, localRef.day);
    final date = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(date).inDays;

    if (diffDays == 0) {
      return _time12.format(local);
    }
    if (diffDays == 1) {
      return 'Yesterday';
    }
    if (local.year == localRef.year) {
      return _dayMonth.format(local);
    }
    return _shortDate.format(local);
  }

  static String formatMessageTime(DateTime dateTime) {
    return _time12.format(dateTime.toLocal());
  }

  static String formatDateDivider(DateTime dateTime, {DateTime? now}) {
    final ref = now ?? DateTime.now();
    final local = dateTime.toLocal();
    final localRef = ref.toLocal();
    final today = DateTime(localRef.year, localRef.month, localRef.day);
    final date = DateTime(local.year, local.month, local.day);
    final diffDays = today.difference(date).inDays;

    if (diffDays == 0) return 'Today';
    if (diffDays == 1) return 'Yesterday';
    return _fullDivider.format(local);
  }

  static String formatMonthYear(DateTime? month) {
    if (month == null) return 'All Time';
    return _monthYear.format(month);
  }

  static String formatCompactDateTime(DateTime dateTime) {
    return _dateTimeCompact.format(dateTime.toLocal());
  }

  static String smsTabLabel(SmsTab tab) {
    switch (tab) {
      case SmsTab.all:
        return 'All';
      case SmsTab.personal:
        return 'Personal';
      case SmsTab.transactions:
        return 'Transactions';
      case SmsTab.otp:
        return 'OTP';
      case SmsTab.promos:
        return 'Promos';
    }
  }

  static String instrumentLabel(Instrument instrument) {
    switch (instrument) {
      case Instrument.upi:
        return 'UPI';
      case Instrument.card:
        return 'Card';
      case Instrument.netbanking:
        return 'NetBanking';
      case Instrument.atm:
        return 'ATM';
      case Instrument.wallet:
        return 'Wallet';
      case Instrument.unknown:
        return 'Other';
    }
  }

  static String aiEngineLabel(AiEngineType engine) {
    switch (engine) {
      case AiEngineType.demo:
        return 'Demo (Offline)';
      case AiEngineType.cloudflareWorkersAi:
        return 'Cloudflare Workers AI';
      case AiEngineType.onDevice:
        return 'On-Device';
      case AiEngineType.off:
        return 'Off';
    }
  }

  static String uiDensityLabel(UiDensity density) {
    switch (density) {
      case UiDensity.compact:
        return 'Compact';
      case UiDensity.comfortable:
        return 'Comfortable';
      case UiDensity.cozy:
        return 'Cozy';
    }
  }

  static IconData categoryIcon(String iconName) {
    switch (iconName) {
      case 'restaurant':
        return Icons.restaurant_rounded;
      case 'directions_car':
        return Icons.directions_car_rounded;
      case 'receipt_long':
        return Icons.receipt_long_rounded;
      case 'shopping_bag':
        return Icons.shopping_bag_rounded;
      case 'swap_horiz':
        return Icons.swap_horiz_rounded;
      case 'flight':
        return Icons.flight_rounded;
      case 'medical_services':
        return Icons.medical_services_rounded;
      case 'movie':
        return Icons.movie_rounded;
      case 'home':
        return Icons.home_rounded;
      default:
        return Icons.category_rounded;
    }
  }

  static IconData smsStatusIcon(SmsStatus status) {
    switch (status) {
      case SmsStatus.received:
        return Icons.done_rounded;
      case SmsStatus.sending:
        return Icons.schedule_rounded;
      case SmsStatus.sent:
        return Icons.done_rounded;
      case SmsStatus.delivered:
        return Icons.done_all_rounded;
      case SmsStatus.failed:
        return Icons.error_outline_rounded;
      case SmsStatus.scheduled:
        return Icons.schedule_send_rounded;
    }
  }
}
