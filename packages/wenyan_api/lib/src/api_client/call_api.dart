// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i9;

import 'package:dio/dio.dart' as _i12;
import 'package:tonik_util/tonik_util.dart' as _i10;
import 'package:wenyan_api/src/model/call_create_request.dart' as _i14;
import 'package:wenyan_api/src/operation/create_call.dart' as _i3;
import 'package:wenyan_api/src/operation/delete_call.dart' as _i5;
import 'package:wenyan_api/src/operation/end_call.dart' as _i6;
import 'package:wenyan_api/src/operation/get_call.dart' as _i4;
import 'package:wenyan_api/src/operation/list_call_messages.dart' as _i8;
import 'package:wenyan_api/src/operation/list_calls.dart' as _i2;
import 'package:wenyan_api/src/operation/new_call_ticket.dart' as _i7;
import 'package:wenyan_api/src/response_wrapper/create_call_response.dart'
    as _i13;
import 'package:wenyan_api/src/response_wrapper/delete_call_response.dart'
    as _i16;
import 'package:wenyan_api/src/response_wrapper/end_call_response.dart' as _i17;
import 'package:wenyan_api/src/response_wrapper/get_call_response.dart' as _i15;
import 'package:wenyan_api/src/response_wrapper/list_call_messages_response.dart'
    as _i19;
import 'package:wenyan_api/src/response_wrapper/list_calls_response.dart'
    as _i11;
import 'package:wenyan_api/src/response_wrapper/new_call_ticket_response.dart'
    as _i18;
import 'package:wenyan_api/src/server/server.dart' as _i1;

/// 发起通话与通话历史。通话中实时信令走独立的 WebSocket 通道。
class CallApi {
  CallApi(_i1.Server server)
    : _listCalls = _i2.ListCalls(server.baseUrl, () => server.dio),
      _createCall = _i3.CreateCall(server.baseUrl, () => server.dio),
      _getCall = _i4.GetCall(server.baseUrl, () => server.dio),
      _deleteCall = _i5.DeleteCall(server.baseUrl, () => server.dio),
      _endCall = _i6.EndCall(server.baseUrl, () => server.dio),
      _newCallTicket = _i7.NewCallTicket(server.baseUrl, () => server.dio),
      _listCallMessages = _i8.ListCallMessages(
        server.baseUrl,
        () => server.dio,
      );

  final _i2.ListCalls _listCalls;

  final _i3.CreateCall _createCall;

  final _i4.GetCall _getCall;

  final _i5.DeleteCall _deleteCall;

  final _i6.EndCall _endCall;

  final _i7.NewCallTicket _newCallTicket;

  final _i8.ListCallMessages _listCallMessages;

  /// 通话历史
  /// 当前账号的通话记录，按创建时间倒序分页。`before` 为上一页响应里
  /// `next_cursor` 的值（不包含），首次请求不传；`next_cursor` 为 null 表示
  /// 没有更早的通话。换设备登录后同一账号看到同一份历史（M4 验收）。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i9.Future<
    _i10.TonikResult<_i11.ListCallsResponse, _i12.Response<_i9.Object?>>
  >
  listCalls({
    _i9.DateTime? before,
    _i9.int? limit,
    _i10.TonikCancellation? cancellation,
  }) async =>
      this._listCalls(before: before, limit: limit, cancellation: cancellation);

  /// 发起通话
  /// 创建一路通话（CALL-15）。请求体带客户端生成的 `idempotency_key`；创建请求
  /// 不自动重试，同一账号同一幂等键重复提交返回同一通通话（HTTP 200），
  /// 不会二次创建。同一账号同时只允许一路未结束的通话（QUOTA-07）。
  ///
  /// 服务端按以下顺序校验，命中即拒绝：角色属于当前账号且形象已就绪；该账号
  /// 没有未结束的通话（否则 409 `callActive`）；全平台活动通话未达上限
  /// （默认 5，达到时 429 `platformBusy`）；可用额度不少于 60 秒（否则
  /// 400 `insufficientQuota`）。
  ///
  ///
  /// Response 400 (application/json):
  /// **Example** "invalidRequest":
  /// ```json
  /// {
  ///   "error": "invalidRequest"
  /// }
  /// ```
  ///
  /// **Example** "characterNotReady":
  /// ```json
  /// {
  ///   "error": "characterNotReady"
  /// }
  /// ```
  ///
  /// **Example** "insufficientQuota":
  /// ```json
  /// {
  ///   "error": "insufficientQuota"
  /// }
  /// ```
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 409 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "callActive"
  /// }
  /// ```
  ///
  /// Response 429 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "platformBusy"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i9.Future<
    _i10.TonikResult<_i13.CreateCallResponse, _i12.Response<_i9.Object?>>
  >
  createCall({
    required _i14.CallCreateRequest body,
    _i10.TonikCancellation? cancellation,
  }) async => this._createCall(body: body, cancellation: cancellation);

  /// 通话详情
  /// 一路通话的完整状态：状态、结束原因、计费秒数、未覆盖秒数。结算完成后
  /// `billed_seconds` 才有值（QUOTA-05：以 Vidu 返回的数字为准）。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i9.Future<_i10.TonikResult<_i15.GetCallResponse, _i12.Response<_i9.Object?>>>
  getCall({
    required _i9.String id,
    _i10.TonikCancellation? cancellation,
  }) async => this._getCall(id: id, cancellation: cancellation);

  /// 删除通话记录
  /// 从当前账号的视野删除这通通话（PRD §5"历史记录 / 详情"的删除（服务端生效），
  /// DATA-03）。删除后它不再出现在通话历史里，按 id 查询详情与对话内容一律 404，
  /// 也不再发放重连凭证。
  ///
  /// 删除只是从该用户的视野隐藏：额度流水里关联这通通话的条目按对账要求保留
  /// （AUTH-10 通话流水保留的同一精神），管理后台仍然可见；已在进行的结算不受影响，
  /// 删除后照常完成并写入计费数字。
  ///
  /// 只有不占用通话的通话可以删除。仍在进行中的通话（尚未挂断，或创建后尚未走到
  /// 终态）返回 409 `callActive`：先挂断（`POST /v1/calls/{id}/end`）、等它结束
  /// 再删除。已挂断、结算尚在进行的通话可以删除。
  ///
  /// 已删除的通话、不属于本账号的通话与不存在的 id 同样返回 404；对同一通通话
  /// 重复删除第二次起也是 404。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 409 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "callActive"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i9.Future<
    _i10.TonikResult<_i16.DeleteCallResponse, _i12.Response<_i9.Object?>>
  >
  deleteCall({
    required _i9.String id,
    _i10.TonikCancellation? cancellation,
  }) async => this._deleteCall(id: id, cancellation: cancellation);

  /// 结束通话
  /// 主动挂断（END-01）。幂等：对同一通通话重复调用返回同一结果，不会二次结算；
  /// 对已经结束的通话调用也返回该通话的当前状态。服务端随后向 Vidu 查询实际
  /// 计费秒数并结算（QUOTA-05），客户端从通话详情读取最终计费。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i9.Future<_i10.TonikResult<_i17.EndCallResponse, _i12.Response<_i9.Object?>>>
  endCall({
    required _i9.String id,
    _i10.TonikCancellation? cancellation,
  }) async => this._endCall(id: id, cancellation: cancellation);

  /// 申请新的通话凭证
  /// 控制通道断开后 15 秒内重连时使用（CALL-19）。新凭证一次性、60 秒有效，
  /// 签发后旧凭证作废。通话已结束（settled/failed）时返回 409 `callEnded`。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 409 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "callEnded"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i9.Future<
    _i10.TonikResult<_i18.NewCallTicketResponse, _i12.Response<_i9.Object?>>
  >
  newCallTicket({
    required _i9.String id,
    _i10.TonikCancellation? cancellation,
  }) async => this._newCallTicket(id: id, cancellation: cancellation);

  /// 通话的对话内容
  /// 通话中的实时转写（CALL-12），按序号升序分页返回，已按服务端存储解密。
  /// `after` 为上一页最后一条的 `seq`（不包含），首次请求不传；`next_cursor`
  /// 是下一页的 `after` 值，为 null 表示没有更多。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i9.Future<
    _i10.TonikResult<_i19.ListCallMessagesResponse, _i12.Response<_i9.Object?>>
  >
  listCallMessages({
    required _i9.String id,
    _i9.int? after,
    _i9.int? limit,
    _i10.TonikCancellation? cancellation,
  }) async => this._listCallMessages(
    id: id,
    after: after,
    limit: limit,
    cancellation: cancellation,
  );
}
