import 'package:dio/dio.dart';
import 'package:mini_mart_flutter/const/string_value.dart';
import 'package:mini_mart_flutter/features/shift/model/shift.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_cash.dart';
import 'package:mini_mart_flutter/features/shift/model/shift_history.dart';

class ShiftRepository {
  ShiftRepository(this._dio);

  final Dio _dio;

  Future<OpenShift?> current() async {
    final data = await _get(StringValue.apiCurrentShiftPath);
    if (data == null || data == StringValue.empty) return null;
    return OpenShift.fromJson(data);
  }

  Future<ShiftHistoryResult> history({
    required int page,
    ShiftHistoryStatus? status,
    int? cashierId,
  }) async {
    final data = await _get(StringValue.apiShiftHistoryPath, {
      'page': page.toString(),
      if (status != null) 'status': status.apiValue,
      if (cashierId != null) 'cashierId': cashierId.toString(),
    });
    return ShiftHistoryResult.fromJson(data, page: page);
  }

  Future<int> open(int openingCash) async {
    final data = await _post(StringValue.apiOpenShiftPath, {
      'openingCash': ShiftCash.toJson(openingCash),
    }, status: 201);
    if (data case {'shiftId': final int id}) return id;
    throw const FormatException();
  }

  Future<ShiftReconciliation> close(int id, int actualCash, String note) async {
    final data = await _post(StringValue.apiCloseShiftPath, {
      'shiftId': id,
      'actualCash': ShiftCash.toJson(actualCash),
      if (note.isNotEmpty) 'note': note,
    });
    return ShiftReconciliation.fromJson(data);
  }

  Future<List<PendingShift>> pending() async {
    final data = await _get(StringValue.apiPendingShiftsPath);
    if (data is! List<Object?>) throw const FormatException();
    return data.map(PendingShift.fromJson).toList(growable: false);
  }

  Future<void> approve(int id) async {
    final data = await _post(StringValue.apiApproveShiftPath, {'shiftId': id});
    if (data case {
      'shiftId': final int returnedId,
      'status': 'CLOSED',
    } when returnedId == id) {
      return;
    }
    throw const FormatException();
  }

  Future<Object?> _get(String path, [Map<String, String>? query]) async {
    final uri = _uri(path).replace(queryParameters: query);
    final response = await _dio.getUri<Object?>(uri);
    if (response.statusCode != 200) throw const FormatException();
    return response.data;
  }

  Future<Object?> _post(
    String path,
    Map<String, Object> body, {
    int status = 200,
  }) async {
    final response = await _dio.postUri<Object?>(_uri(path), data: body);
    if (response.statusCode != status) throw const FormatException();
    return response.data;
  }

  Uri _uri(String path) => Uri.parse(_dio.options.baseUrl).resolve(path);
}
