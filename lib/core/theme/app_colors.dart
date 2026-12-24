import 'package:material_ui/material_ui.dart';

/// Academic palette for Kasdi Merbah University – Ouargla.
abstract final class AppColors {
  // Light
  static const Color lightBackground = Color(0xFFF3F6FB);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF1D426B);
  static const Color lightAccent = Color(0xFFB78A2B);
  static const Color lightText = Color(0xFF14243A);
  static const Color lightMutedText = Color(0xFF5B6B81);
  static const Color lightBorder = Color(0xFFDCE5F0);

  // Dark
  static const Color darkBackground = Color(0xFF0D1726);
  static const Color darkCard = Color(0xFF17263A);
  static const Color darkPrimary = Color(0xFF79AEE8);
  static const Color darkAccent = Color(0xFFD6B35E);
  static const Color darkText = Color(0xFFF0F4FA);
  static const Color darkMutedText = Color(0xFFA4B3C6);
  static const Color darkBorder = Color(0xFF2C405A);

  // Status
  static const Color accepted = Color(0xFF16A34A);
  static const Color pending = Color(0xFFD97706);
  static const Color rejected = Color(0xFFDC2626);
  static const Color draft = Color(0xFF64748B);

  static const Color acceptedDark = Color(0xFF4ADE80);
  static const Color pendingDark = Color(0xFFFBBF24);
  static const Color rejectedDark = Color(0xFFF87171);
  static const Color draftDark = Color(0xFF94A3B8);
}

/// Status badge colors, available via `Theme.of(context).extension<StatusColors>()!`.
@immutable
class StatusColors extends ThemeExtension<StatusColors> {
  const StatusColors({
    required this.accepted,
    required this.pending,
    required this.rejected,
    required this.draft,
  });

  final Color accepted;
  final Color pending;
  final Color rejected;
  final Color draft;

  static const StatusColors light = StatusColors(
    accepted: AppColors.accepted,
    pending: AppColors.pending,
    rejected: AppColors.rejected,
    draft: AppColors.draft,
  );

  static const StatusColors dark = StatusColors(
    accepted: AppColors.acceptedDark,
    pending: AppColors.pendingDark,
    rejected: AppColors.rejectedDark,
    draft: AppColors.draftDark,
  );

  @override
  StatusColors copyWith({
    Color? accepted,
    Color? pending,
    Color? rejected,
    Color? draft,
  }) {
    return StatusColors(
      accepted: accepted ?? this.accepted,
      pending: pending ?? this.pending,
      rejected: rejected ?? this.rejected,
      draft: draft ?? this.draft,
    );
  }

  @override
  StatusColors lerp(ThemeExtension<StatusColors>? other, double t) {
    if (other is! StatusColors) return this;
    return StatusColors(
      accepted: Color.lerp(accepted, other.accepted, t)!,
      pending: Color.lerp(pending, other.pending, t)!,
      rejected: Color.lerp(rejected, other.rejected, t)!,
      draft: Color.lerp(draft, other.draft, t)!,
    );
  }
}
