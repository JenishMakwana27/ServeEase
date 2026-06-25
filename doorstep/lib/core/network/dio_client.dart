import 'dart:io';
import 'package:dio/dio.dart';
import '../storage/secure_storage.dart';

class DioClient {
  final Dio _dio = Dio();
  final SecureStorage _storage = SecureStorage();

  DioClient() {
    _dio.options.baseUrl = _getBaseUrl();
    _dio.options.connectTimeout = const Duration(seconds: 15);
    _dio.options.receiveTimeout = const Duration(seconds: 15);

    // Request & JWT Token injection interceptor
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          // Read token from secure storage
          final token = await _storage.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          // Print logs for easy debugging
          print(
            '[API REQ] ${options.method} -> ${options.baseUrl}${options.path}',
          );
          if (options.data != null) {
            print('[API REQ DATA] ${options.data}');
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          print(
            '[API RESP] Status: ${response.statusCode} <- ${response.requestOptions.path}',
          );
          return handler.next(response);
        },
       onError: (DioException error, handler) {
  print('[API ERR] Path: ${error.requestOptions.path}, Message: ${error.message}, Data: ${error.response?.data}');
  print('[API ERR TYPE] ${error.type}');
  print('[API ERR DETAIL] ${error.error}');
  return handler.next(error);
},
      ),
    );
  }

  Dio get dio => _dio;

  String _getBaseUrl() {
    // Detect if running inside Android Emulator or regular device/iOS/Web
    // Default to localhost:3000. For Android emulator, use 10.0.2.2:3000
    const String localNetworkIp =
        '10.203.150.198'; // <-- CHANGE THIS to your real IP
    try {
      if (Platform.isAndroid) {
        return 'http://$localNetworkIp:3000';
      }
    } catch (_) {
      // In web or environments where Platform is unsupported
    }
    return 'http://localhost:3000';
  }
}
