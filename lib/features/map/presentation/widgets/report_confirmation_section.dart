import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/errors/app_failure.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../data/map_repository_providers.dart';
import '../../domain/flood_report.dart';

final userReportConfirmationProvider =
    FutureProvider.family<ConfirmationType?, String>((ref, reportId) async {
      final user = ref.watch(authControllerProvider).asData?.value;
      if (user == null) return null;
      return ref
          .watch(floodReportRepositoryProvider)
          .getUserConfirmation(reportId: reportId, userId: user.uid);
    });

/// Bagian aksi konfirmasi warga ("Masih banjir" / "Sudah surut").
/// Membatasi 1 konfirmasi per pengguna per laporan.
class ReportConfirmationSection extends ConsumerStatefulWidget {
  const ReportConfirmationSection({super.key, required this.report});

  final FloodReport report;

  @override
  ConsumerState<ReportConfirmationSection> createState() =>
      _ReportConfirmationSectionState();
}

class _ReportConfirmationSectionState
    extends ConsumerState<ReportConfirmationSection> {
  bool _isSubmitting = false;

  Future<void> _submit(ConfirmationType type) async {
    setState(() => _isSubmitting = true);
    try {
      await ref.read(authControllerProvider.notifier).ensureSignedIn();
      final user = ref.read(authControllerProvider).asData?.value;
      if (user == null) {
        throw const AuthFailure('Gagal memverifikasi sesi pengguna.');
      }

      await ref
          .read(floodReportRepositoryProvider)
          .confirmReport(
            reportId: widget.report.id,
            userId: user.uid,
            type: type,
          );

      ref.invalidate(userReportConfirmationProvider(widget.report.id));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Terima kasih! Konfirmasi "${type.label}" tersimpan.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mapToAppFailure(e).message)),
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final confirmAsync = ref.watch(
      userReportConfirmationProvider(widget.report.id),
    );
    final existing = confirmAsync.asData?.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Verifikasi Kondisi Terkini',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        if (existing != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.colorScheme.secondaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  color: theme.colorScheme.onSecondaryContainer,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Anda sudah mengonfirmasi: "${existing.label}".',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSecondaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          )
        else ...[
          Text(
            'Bantu warga lain dengan mengonfirmasi situasi saat ini (1x per akun).',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: _isSubmitting
                      ? null
                      : () => _submit(ConfirmationType.stillFlooded),
                  icon: const Icon(Icons.waves_rounded),
                  label: const Text('Masih banjir'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSubmitting
                      ? null
                      : () => _submit(ConfirmationType.receded),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Sudah surut'),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
