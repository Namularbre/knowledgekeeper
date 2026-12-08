import 'package:dio/dio.dart';

/// Erreur renvoyée par l'API (corps `{"error": "<code>"}`) ou erreur réseau.
class ApiException implements Exception {
  const ApiException({required this.code, this.statusCode});

  /// Code d'erreur de l'API (ex. `invalid_credentials`) ou code interne au client
  /// (`network_error`, `timeout`, `unknown_error`).
  final String code;

  /// Statut HTTP, null si la requête n'a pas atteint le serveur.
  final int? statusCode;

  /// Convertit une erreur dio en [ApiException].
  factory ApiException.fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const ApiException(code: 'timeout');
      case DioExceptionType.connectionError:
        return const ApiException(code: 'network_error');
      default:
        break;
    }

    final response = error.response;
    final data = response?.data;
    final code = data is Map && data['error'] is String
        ? data['error'] as String
        : 'unknown_error';
    return ApiException(code: code, statusCode: response?.statusCode);
  }

  /// Message lisible par l'utilisateur.
  String get message => _messages[code] ?? 'Something went wrong. Please try again.';

  // Table code API -> message affiché. À compléter au fil des features.
  static const Map<String, String> _messages = {
    'network_error': 'Unable to reach the server. Check your connection.',
    'timeout': 'The server took too long to respond.',
    'unauthorized': 'Your session has expired. Please sign in again.',
    'missing_bearer_token': 'Your session has expired. Please sign in again.',
    'invalid_access_token': 'Your session has expired. Please sign in again.',
    'invalid_credentials': 'Invalid email or password.',
    'invalid_refresh_token': 'Your session has expired. Please sign in again.',
    'invalid_request': 'The request is invalid. Please check the form.',
    'email_already_taken': 'An account already exists with this email.',
    'weak_password': 'The password must be at least 8 characters long.',
    'invalid_email': 'This email address is not valid.',
    'forbidden': 'You are not allowed to do this.',
    'method_not_allowed': 'This action is not supported by the server.',
    'upload_too_large': 'The file is too large.',
    'unsupported_or_malformed_file': 'Only PDF, TXT and DOCX files are supported.',
    'invalid_metadata': 'The document name or description is invalid.',
    'storage_failure': 'The file storage is unavailable. Please try again later.',
    'document_not_found': 'This document no longer exists.',
    'internal_error': 'The server encountered an error.',
  };

  @override
  String toString() => 'ApiException($code, status: $statusCode)';
}
