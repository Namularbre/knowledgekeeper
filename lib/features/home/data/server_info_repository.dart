import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';

/// Réponse de `GET /version`.
class ServerInfo {
  const ServerInfo({required this.apiName, required this.version});

  final String apiName;
  final String version;

  factory ServerInfo.fromJson(Map<String, dynamic> json) => ServerInfo(
        apiName: json['api'] as String? ?? '',
        version: json['version'] as String? ?? '',
      );
}

/// Vérifie que l'API est joignable (route publique, sans token).
class ServerInfoRepository {
  ServerInfoRepository(this._dio);

  final Dio _dio;

  Future<ServerInfo> fetch() async {
    try {
      final response = await _dio.get<Map<String, dynamic>>('/version');
      return ServerInfo.fromJson(response.data ?? const {});
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

final serverInfoRepositoryProvider = Provider<ServerInfoRepository>(
  (ref) => ServerInfoRepository(ref.watch(dioProvider)),
);

final serverInfoProvider = FutureProvider<ServerInfo>(
  (ref) => ref.watch(serverInfoRepositoryProvider).fetch(),
);
