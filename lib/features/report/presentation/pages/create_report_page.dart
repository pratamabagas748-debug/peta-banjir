import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../map/presentation/providers/map_providers.dart';
import '../../domain/report_validator.dart';
import '../providers/create_report_provider.dart';
import '../widgets/map_location_picker.dart';
import '../widgets/photo_picker_grid.dart';
import '../widgets/water_level_selector.dart';

/// Halaman form Lapor Banjir yang cepat dan nyaman dipakai satu tangan.
class CreateReportPage extends ConsumerStatefulWidget {
  const CreateReportPage({super.key});

  @override
  ConsumerState<CreateReportPage> createState() => _CreateReportPageState();
}

class _CreateReportPageState extends ConsumerState<CreateReportPage> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final notifier = ref.read(createReportProvider.notifier);
      notifier.clearError();
      if (!ref.read(createReportProvider).hasManualLocation) {
        notifier.useCurrentLocation();
      }
    });
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _formKey.currentState?.validate() ?? false;
    if (!valid) return;

    final created = await ref
        .read(createReportProvider.notifier)
        .submit(description: _descriptionController.text);

    if (!mounted) return;
    if (created != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan banjir berhasil dikirim. Terima kasih!'),
        ),
      );
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        if (router.canPop()) {
          router.pop(created);
        } else {
          router.go('/');
        }
      } else {
        await Navigator.of(context).maybePop(created);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(createReportProvider);
    final notifier = ref.read(createReportProvider.notifier);
    final showTiles = ref.watch(enableMapTilesProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Lapor Titik Banjir')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            const _StepHeader(number: '1', title: 'Lokasi Kejadian'),
            const SizedBox(height: 8),
            MapLocationPicker(
              location: state.location,
              isLoadingLocation: state.isLoadingLocation,
              onUseGps: notifier.useCurrentLocation,
              onLocationChanged: notifier.setLocation,
              showTiles: showTiles,
            ),
            const SizedBox(height: 18),
            const _StepHeader(number: '2', title: 'Ketinggian Air'),
            const SizedBox(height: 8),
            WaterLevelSelector(
              waterLevelCm: state.waterLevelCm,
              onChanged: notifier.setWaterLevel,
            ),
            const SizedBox(height: 18),
            const _StepHeader(number: '3', title: 'Kondisi & Foto Lapangan'),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descriptionController,
              maxLines: 3,
              maxLength: 300,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                labelText: 'Deskripsi Singkat Kondisi',
                hintText:
                    'Contoh: Depan pasar tergenang selutut, motor tidak bisa lewat.',
                alignLabelWithHint: true,
              ),
              validator: ReportValidator.validateDescription,
            ),
            const SizedBox(height: 12),
            PhotoPickerGrid(
              photos: state.photos,
              isPicking: state.isPickingPhoto,
              onPick: notifier.pickPhoto,
              onRemove: notifier.removePhotoAt,
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            border: Border(
              top: BorderSide(color: theme.colorScheme.outlineVariant),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.errorMessage != null) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 18,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          state.errorMessage!,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: state.isSubmitting ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: theme.colorScheme.error,
                    foregroundColor: theme.colorScheme.onError,
                  ),
                  icon: state.isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.send_rounded),
                  label: Text(
                    state.isSubmitting ? 'Mengirim Laporan...' : 'Kirim Laporan',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.number, required this.title});

  final String number;
  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            number,
            style: theme.textTheme.labelMedium?.copyWith(
              color: colors.onPrimary,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.2,
          ),
        ),
      ],
    );
  }
}
