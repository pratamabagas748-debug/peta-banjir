import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/errors/app_failure.dart';
import '../../../../core/services/image_service.dart';
import '../../../../core/services/location_service.dart';
import '../../../auth/presentation/auth_providers.dart';
import '../../../map/data/map_repository_providers.dart';
import '../../../map/domain/flood_report.dart';
import '../../../map/domain/flood_report_repository.dart';
import '../../../map/presentation/providers/map_providers.dart';
import '../../domain/report_validator.dart';

class CreateReportState {
  const CreateReportState({
    required this.location,
    this.waterLevelCm = 35,
    this.photos = const [],
    this.isLoadingLocation = false,
    this.isPickingPhoto = false,
    this.isSubmitting = false,
    this.errorMessage,
    this.hasManualLocation = false,
  });

  final LatLng location;
  final int waterLevelCm;
  final List<File> photos;
  final bool isLoadingLocation;
  final bool isPickingPhoto;
  final bool isSubmitting;
  final String? errorMessage;
  final bool hasManualLocation;

  CreateReportState copyWith({
    LatLng? location,
    int? waterLevelCm,
    List<File>? photos,
    bool? isLoadingLocation,
    bool? isPickingPhoto,
    bool? isSubmitting,
    String? errorMessage,
    bool clearError = false,
    bool? hasManualLocation,
  }) {
    return CreateReportState(
      location: location ?? this.location,
      waterLevelCm: waterLevelCm ?? this.waterLevelCm,
      photos: photos ?? this.photos,
      isLoadingLocation: isLoadingLocation ?? this.isLoadingLocation,
      isPickingPhoto: isPickingPhoto ?? this.isPickingPhoto,
      isSubmitting: isSubmitting ?? this.isSubmitting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      hasManualLocation: hasManualLocation ?? this.hasManualLocation,
    );
  }
}

class CreateReportNotifier extends Notifier<CreateReportState> {
  @override
  CreateReportState build() {
    final initialLoc =
        ref.read(userLocationProvider).asData?.value ??
        AppConstants.defaultCenter;
    return CreateReportState(location: initialLoc);
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  void setLocation(LatLng latLng, {bool manual = true}) {
    state = state.copyWith(
      location: latLng,
      hasManualLocation: manual,
      clearError: true,
    );
  }

  Future<void> useCurrentLocation() async {
    state = state.copyWith(isLoadingLocation: true, clearError: true);
    try {
      final pos = await ref.read(locationServiceProvider).getCurrentPosition();
      state = state.copyWith(
        location: pos,
        isLoadingLocation: false,
        hasManualLocation: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoadingLocation: false,
        errorMessage: mapToAppFailure(e).message,
      );
    }
  }

  void setWaterLevel(int cm) {
    state = state.copyWith(waterLevelCm: cm, clearError: true);
  }

  Future<void> pickPhoto(PhotoSource source) async {
    if (state.photos.length >= AppConstants.maxReportPhotos) {
      state = state.copyWith(
        errorMessage:
            'Maksimal ${AppConstants.maxReportPhotos} foto per laporan.',
      );
      return;
    }
    state = state.copyWith(isPickingPhoto: true, clearError: true);
    try {
      final file = await ref
          .read(imageServiceProvider)
          .pickAndCompressPhoto(source);
      if (file == null) {
        state = state.copyWith(isPickingPhoto: false);
        return;
      }
      state = state.copyWith(
        photos: [...state.photos, file],
        isPickingPhoto: false,
      );
    } catch (e) {
      state = state.copyWith(
        isPickingPhoto: false,
        errorMessage: mapToAppFailure(e).message,
      );
    }
  }

  void addPhotoForTest(File file) {
    if (state.photos.length >= AppConstants.maxReportPhotos) return;
    state = state.copyWith(
      photos: [...state.photos, file],
      clearError: true,
    );
  }

  void removePhotoAt(int index) {
    final next = List<File>.from(state.photos)..removeAt(index);
    state = state.copyWith(photos: next, clearError: true);
  }

  void reset() {
    final initialLoc =
        ref.read(userLocationProvider).asData?.value ??
        AppConstants.defaultCenter;
    state = CreateReportState(location: initialLoc);
  }

  Future<FloodReport?> submit({required String description}) async {
    final photoError = ReportValidator.validatePhotos(state.photos);
    if (photoError != null) {
      state = state.copyWith(errorMessage: photoError);
      return null;
    }
    final levelError = ReportValidator.validateWaterLevel(state.waterLevelCm);
    if (levelError != null) {
      state = state.copyWith(errorMessage: levelError);
      return null;
    }

    state = state.copyWith(isSubmitting: true, clearError: true);
    try {
      await ref.read(authControllerProvider.notifier).ensureSignedIn();
      final user = ref.read(authControllerProvider).asData?.value;
      if (user == null) {
        throw const AuthFailure('Sesi pengguna belum siap. Coba lagi.');
      }

      final created = await ref
          .read(floodReportRepositoryProvider)
          .createReport(
            CreateReportParams(
              userId: user.uid,
              latitude: state.location.latitude,
              longitude: state.location.longitude,
              waterLevelCm: state.waterLevelCm,
              description: description,
              photoFiles: state.photos,
            ),
          );

      reset();
      return created;
    } catch (e) {
      state = state.copyWith(
        isSubmitting: false,
        errorMessage: mapToAppFailure(e).message,
      );
      return null;
    }
  }
}

final createReportProvider =
    NotifierProvider<CreateReportNotifier, CreateReportState>(
      CreateReportNotifier.new,
    );
