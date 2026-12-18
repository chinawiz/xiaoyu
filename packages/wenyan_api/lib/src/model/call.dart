// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/call_rtc_model.dart' as _i5;
import 'package:wenyan_api/src/model/call_status_model.dart' as _i4;

/// 一路通话。创建应答里带接入凭证；结束后的通话从通话详情读取计费。
@_i2.immutable
class Call extends _i1.ObjectParameterEncodable implements _i1.UriEncodable {
  const Call({
    required this.id,
    required this.characterId,
    required this.status,
    required this.rtc,
    required this.ticketExpiresAt,
    required this.deadlineAt,
    required this.createdAt,
    this.ticket,
  });

  factory Call.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for Call: contains complex types',
    );
  }

  factory Call.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Call');
    return Call(
      id: _$map[r'id'].decodeJsonString(context: r'Call.id'),
      characterId: _$map[r'character_id'].decodeJsonString(
        context: r'Call.character_id',
      ),
      status: _i4.CallStatusModel.fromJson(_$map[r'status']),
      rtc: _$map[r'rtc'] == null
          ? null
          : _i5.CallRtcModel.fromJson(_$map[r'rtc']),
      ticket: _$map[r'ticket'].decodeJsonNullableString(
        context: r'Call.ticket',
      ),
      ticketExpiresAt: _$map[r'ticket_expires_at'].decodeJsonNullableDateTime(
        context: r'Call.ticket_expires_at',
      ),
      deadlineAt: _$map[r'deadline_at'].decodeJsonNullableDateTime(
        context: r'Call.deadline_at',
      ),
      createdAt: _$map[r'created_at'].decodeJsonDateTime(
        context: r'Call.created_at',
      ),
    );
  }

  factory Call.fromForm(_i3.String? value, {required _i3.bool explode}) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for Call: contains complex types',
    );
  }

  /// 通话编号。控制通道与通话接口都以它寻址。
  final _i3.String id;

  final _i3.String characterId;

  /// 通话状态（DESIGN §5.2）。
  final _i4.CallStatusModel status;

  /// 直连声网的入会信息；平台受理后才有。四个字段全为字符串，`user_id` 保持平台签名时的精确形式（客户端以该字符串入会，不得解析成数字）。
  final _i5.CallRtcModel? rtc;

  /// 只在创建应答（201）里出现：一次性通话凭证，60 秒有效；控制通道握手用。重复提交（200）不重复发放。
  final _i3.String? ticket;

  final _i3.DateTime? ticketExpiresAt;

  /// 本路通话的截止时间：计费起点加单次上限与 RTC 凭证到期减 60 秒中较早者。
  final _i3.DateTime? deadlineAt;

  final _i3.DateTime createdAt;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'character_id': this.characterId,
    r'status': this.status.toJson(),
    r'rtc': this.rtc?.toJson(),
    if (this.ticket != null) r'ticket': this.ticket,
    r'ticket_expires_at': this.ticketExpiresAt?.toTimeZonedIso8601String(),
    r'deadline_at': this.deadlineAt?.toTimeZonedIso8601String(),
    r'created_at': this.createdAt.toTimeZonedIso8601String(),
  };

  Call Function({
    _i3.String? id,
    _i3.String? characterId,
    _i4.CallStatusModel? status,
    _i5.CallRtcModel? rtc,
    _i3.String? ticket,
    _i3.DateTime? ticketExpiresAt,
    _i3.DateTime? deadlineAt,
    _i3.DateTime? createdAt,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.String? id,
      _i3.String? characterId,
      _i4.CallStatusModel? status,
      _i3.Object? rtc = _sentinel,
      _i3.Object? ticket = _sentinel,
      _i3.Object? ticketExpiresAt = _sentinel,
      _i3.Object? deadlineAt = _sentinel,
      _i3.DateTime? createdAt,
    }) => Call(
      id: id ?? this.id,
      characterId: characterId ?? this.characterId,
      status: status ?? this.status,
      rtc: _i3.identical(rtc, _sentinel)
          ? this.rtc
          : (rtc as _i5.CallRtcModel?),
      ticket: _i3.identical(ticket, _sentinel)
          ? this.ticket
          : (ticket as _i3.String?),
      ticketExpiresAt: _i3.identical(ticketExpiresAt, _sentinel)
          ? this.ticketExpiresAt
          : (ticketExpiresAt as _i3.DateTime?),
      deadlineAt: _i3.identical(deadlineAt, _sentinel)
          ? this.deadlineAt
          : (deadlineAt as _i3.DateTime?),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Call &&
        other.id == this.id &&
        other.characterId == this.characterId &&
        other.status == this.status &&
        other.rtc == this.rtc &&
        other.ticket == this.ticket &&
        other.ticketExpiresAt == this.ticketExpiresAt &&
        other.deadlineAt == this.deadlineAt &&
        other.createdAt == this.createdAt;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.id,
      this.characterId,
      this.status,
      this.rtc,
      this.ticket,
      this.ticketExpiresAt,
      this.deadlineAt,
      this.createdAt,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for Call: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode Call: complex types cannot be URI-encoded',
    );
  }
}
