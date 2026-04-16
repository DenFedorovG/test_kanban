import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/kpi_config.dart';
import '../models/mo_indicator_row.dart';

class KpiApiException implements Exception {
  KpiApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'KpiApiException($statusCode): $message';
}

class KpiDriveClient {
  KpiDriveClient(this._config);

  final KpiConfig _config;

  Map<String, String> get _authHeaders => {
        'Authorization': 'Bearer ${_config.bearerToken}',
        'Accept': 'application/json',
      };

  Future<List<MoIndicatorRow>> fetchMoIndicators() async {
    final uri = _config.uri('/_api/indicators/get_mo_indicators');
    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_authHeaders);
    request.fields.addAll({
      'period_start': _config.periodStart,
      'period_end': _config.periodEnd,
      'period_key': _config.periodKey,
      'requested_mo_id': '${_config.requestedMoId}',
      'behaviour_key': _config.behaviourKey,
      'with_result': 'false',
      'response_fields': 'name,indicator_to_mo_id,parent_id,order',
      'auth_user_id': '${_config.authUserId}',
    });

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    _throwIfHttpError(response);

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw KpiApiException('Ответ не JSON-объект');
    }

    final status = decoded['STATUS'] as String?;
    final messages = decoded['MESSAGES'];
    if (status != null && status != 'OK') {
      throw KpiApiException('STATUS: $status ${_stringifyMessages(messages)}');
    }

    final data = decoded['DATA'];
    if (data is! Map<String, dynamic>) {
      throw KpiApiException('Нет поля DATA');
    }

    final rowsRaw = data['rows'];
    if (rowsRaw is! List<dynamic>) {
      throw KpiApiException('DATA.rows не массив');
    }

    return rowsRaw
        .whereType<Map<String, dynamic>>()
        .map(MoIndicatorRow.fromJson)
        .toList();
  }

  Future<void> saveIndicatorField({
    required int indicatorToMoId,
    required String fieldName,
    required String fieldValue,
  }) async {
    const path = '/_api/indicators/save_indicator_instance_field';
    final uri = _config.uri(path);

    if (kDebugMode) {
      debugPrint(
        '[kpi_api] POST $path (multipart) '
        'indicator_to_mo_id=$indicatorToMoId '
        'field_name=$fieldName field_value=$fieldValue '
        'period=${_config.periodStart}…${_config.periodEnd} '
        'auth_user_id=${_config.authUserId}',
      );
    }

    final request = http.MultipartRequest('POST', uri);
    request.headers.addAll(_authHeaders);
    request.fields.addAll({
      'period_start': _config.periodStart,
      'period_end': _config.periodEnd,
      'period_key': _config.periodKey,
      'indicator_to_mo_id': '$indicatorToMoId',
      'field_name': fieldName,
      'field_value': fieldValue,
      'auth_user_id': '${_config.authUserId}',
    });

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (kDebugMode) {
      final snippet = response.body.length > 160
          ? '${response.body.substring(0, 160)}…'
          : response.body;
      debugPrint(
        '[kpi_api] POST $path → HTTP ${response.statusCode} body: $snippet',
      );
    }

    _throwIfHttpError(response);

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      final status = decoded['STATUS'] as String?;
      if (status != null && status != 'OK') {
        throw KpiApiException(
          'save: STATUS $status ${_stringifyMessages(decoded['MESSAGES'])}',
        );
      }
    }

    if (kDebugMode) {
      debugPrint('[kpi_api] save_indicator_instance_field: OK (parsed STATUS)');
    }
  }

  void _throwIfHttpError(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) return;
    throw KpiApiException(
      response.body.length > 200          ? '${response.body.substring(0, 200)}…'
          : response.body,
      statusCode: response.statusCode,
    );
  }

  String _stringifyMessages(dynamic messages) {
    if (messages == null) return '';
    try {
      return jsonEncode(messages);
    } catch (_) {
      return '$messages';
    }
  }
}
