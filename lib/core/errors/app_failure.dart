import 'dart:io';

import 'package:firebase_core/firebase_core.dart';

/// Representasi error terstruktur yang ramah pengguna (Bahasa Indonesia).
sealed class AppFailure implements Exception {
  const AppFailure(this.message, {this.cause});

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}

class NetworkFailure extends AppFailure {
  const NetworkFailure([
    super.message =
        'Koneksi internet terputus. Periksa jaringan Anda lalu coba lagi.',
    Object? cause,
  ]) : super(cause: cause);
}

class PermissionFailure extends AppFailure {
  const PermissionFailure(
    super.message, {
    this.isPermanentlyDenied = false,
    super.cause,
  });

  final bool isPermanentlyDenied;
}

class LocationServiceDisabledFailure extends AppFailure {
  const LocationServiceDisabledFailure([
    super.message =
        'Layanan lokasi (GPS) mati. Aktifkan GPS untuk mendeteksi posisi Anda.',
    Object? cause,
  ]) : super(cause: cause);
}

class AuthFailure extends AppFailure {
  const AuthFailure(super.message, {super.cause});
}

class ValidationFailure extends AppFailure {
  const ValidationFailure(super.message, {super.cause});
}

class StorageFailure extends AppFailure {
  const StorageFailure(super.message, {super.cause});
}

class UnknownFailure extends AppFailure {
  const UnknownFailure([
    super.message = 'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.',
    Object? cause,
  ]) : super(cause: cause);
}

/// Mengubah exception teknis menjadi [AppFailure] dengan pesan ramah.
AppFailure mapToAppFailure(Object error) {
  if (error is AppFailure) return error;
  if (error is SocketException) {
    return NetworkFailure(
      'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
      error,
    );
  }
  if (error is FirebaseException) {
    switch (error.code) {
      case 'unavailable':
      case 'network-request-failed':
        return NetworkFailure(
          'Jaringan bermasalah saat menghubungi server. Coba lagi sebentar.',
          error,
        );
      case 'permission-denied':
        return AuthFailure(
          'Akses ditolak. Pastikan Anda sudah masuk dan memiliki izin.',
          cause: error,
        );
      case 'unauthenticated':
        return AuthFailure(
          'Sesi autentikasi berakhir. Silakan muat ulang atau masuk kembali.',
          cause: error,
        );
      default:
        return UnknownFailure(
          error.message ?? 'Gagal memproses permintaan ke server.',
          error,
        );
    }
  }
  return UnknownFailure('Terjadi gangguan: $error', error);
}
