import 'package:flutter/material.dart';

String _enumLabel(dynamic value, Map<int, String> labels) {
  final index = int.tryParse(value?.toString() ?? '');
  if (index == null) {
    return value?.toString() ?? '';
  }

  return labels[index] ?? value.toString();
}

String medicationFormLabel(dynamic value) {
  return _enumLabel(value, {
    1: 'Tablet',
    2: 'Injection',
    3: 'Liquid',
    4: 'Capsule',
    5: 'Drops',
    99: 'Other',
  });
}

String medicationStatusLabel(dynamic value) {
  return _enumLabel(value, {
    1: 'Active',
    2: 'As Needed',
    3: 'Archived',
  });
}

String scheduleTypeLabel(dynamic value) {
  return _enumLabel(value, {
    1: 'Every Day',
    2: 'Times Per Day',
    3: 'Custom Days',
  });
}

String intakeStatusLabel(dynamic value) {
  return _enumLabel(value, {
    1: 'Taken',
    2: 'Skipped',
    3: 'Missed',
    4: 'Late',
  });
}

String userRoleLabel(dynamic value) {
  return _enumLabel(value, {
    1: 'Admin',
    2: 'Doctor',
    3: 'Patient',
    4: 'Caregiver',
  });
}

String formatTime(dynamic value) {
  if (value == null) {
    return '--';
  }

  final text = value.toString();
  final parts = text.split(':');
  if (parts.length >= 2) {
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = parts[1].padLeft(2, '0');
    final isMorning = hour < 12;
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    final period = isMorning ? 'AM' : 'PM';
    return '$displayHour:$minute $period';
  }

  return text;
}

String formatDate(dynamic value) {
  if (value == null) {
    return '--';
  }

  final text = value.toString();
  if (text.length >= 10) {
    return text.substring(0, 10);
  }

  return text;
}

List<String> daysFromMask(int mask) {
  const days = [
    'Sun',
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
  ];

  return [
    for (var i = 0; i < days.length; i++)
      if ((mask & (1 << i)) != 0) days[i],
  ];
}

String initialsFromName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) {
    return 'U';
  }

  if (parts.length == 1) {
    return parts.first.substring(0, 1).toUpperCase();
  }

  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}

Color statusColor(dynamic value) {
  final label = medicationStatusLabel(value);
  switch (label) {
    case 'Active':
      return const Color(0xFF0F766E);
    case 'As Needed':
      return const Color(0xFF2563EB);
    case 'Archived':
      return const Color(0xFF6B7280);
    default:
      return const Color(0xFF0F766E);
  }
}

Color intakeStatusColor(dynamic value) {
  final label = intakeStatusLabel(value);
  switch (label) {
    case 'Taken':
      return const Color(0xFF16A34A);
    case 'Skipped':
      return const Color(0xFFF59E0B);
    case 'Missed':
      return const Color(0xFFDC2626);
    case 'Late':
      return const Color(0xFF7C3AED);
    default:
      return const Color(0xFF0F766E);
  }
}
