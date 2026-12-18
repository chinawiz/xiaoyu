// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/call_detail_status_model.dart' as _i4;

/// 通话的当前状态与计费结果。
@_i2.immutable
class CallDetail extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CallDetail({
    required this.id,
    required this.characterId,
    required this.status,
    required this.endReason,
    required this.billedSeconds,
    required this.deductedSeconds,
    required this.uncoveredSeconds,
    required this.createdAt,
    this.viduEndReason,
    this.deadlineAt,
  });

  factory CallDetail.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {
        r'id',
        r'character_id',
        r'status',
        r'end_reason',
        r'vidu_end_reason',
        r'billed_seconds',
        r'deducted_seconds',
        r'uncovered_seconds',
        r'deadline_at',
        r'created_at',
      },
      listKeys: {},
      context: r'CallDetail',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return CallDetail(
      id: _$values[r'id'].decodeSimpleString(context: r'CallDetail.id'),
      characterId: _$values[r'character_id'].decodeSimpleString(
        context: r'CallDetail.character_id',
      ),
      status: _i4.CallDetailStatusModel.fromSimple(
        _$values[r'status'],
        explode: explode,
      ),
      endReason: _$values[r'end_reason'].decodeSimpleNullableString(
        context: r'CallDetail.end_reason',
      ),
      viduEndReason: _$values[r'vidu_end_reason'].decodeSimpleNullableString(
        context: r'CallDetail.vidu_end_reason',
      ),
      billedSeconds: _$values[r'billed_seconds'].decodeSimpleNullableInt(
        context: r'CallDetail.billed_seconds',
      ),
      deductedSeconds: _$values[r'deducted_seconds'].decodeSimpleInt(
        context: r'CallDetail.deducted_seconds',
      ),
      uncoveredSeconds: _$values[r'uncovered_seconds'].decodeSimpleInt(
        context: r'CallDetail.uncovered_seconds',
      ),
      deadlineAt: _$values[r'deadline_at'].decodeSimpleNullableDateTime(
        context: r'CallDetail.deadline_at',
      ),
      createdAt: _$values[r'created_at'].decodeSimpleDateTime(
        context: r'CallDetail.created_at',
      ),
    );
  }

  factory CallDetail.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CallDetail');
    return CallDetail(
      id: _$map[r'id'].decodeJsonString(context: r'CallDetail.id'),
      characterId: _$map[r'character_id'].decodeJsonString(
        context: r'CallDetail.character_id',
      ),
      status: _i4.CallDetailStatusModel.fromJson(_$map[r'status']),
      endReason: _$map[r'end_reason'].decodeJsonNullableString(
        context: r'CallDetail.end_reason',
      ),
      viduEndReason: _$map[r'vidu_end_reason'].decodeJsonNullableString(
        context: r'CallDetail.vidu_end_reason',
      ),
      billedSeconds: _$map[r'billed_seconds'].decodeJsonNullableInt(
        context: r'CallDetail.billed_seconds',
      ),
      deductedSeconds: _$map[r'deducted_seconds'].decodeJsonInt(
        context: r'CallDetail.deducted_seconds',
      ),
      uncoveredSeconds: _$map[r'uncovered_seconds'].decodeJsonInt(
        context: r'CallDetail.uncovered_seconds',
      ),
      deadlineAt: _$map[r'deadline_at'].decodeJsonNullableDateTime(
        context: r'CallDetail.deadline_at',
      ),
      createdAt: _$map[r'created_at'].decodeJsonDateTime(
        context: r'CallDetail.created_at',
      ),
    );
  }

  factory CallDetail.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {
        r'id',
        r'character_id',
        r'status',
        r'end_reason',
        r'vidu_end_reason',
        r'billed_seconds',
        r'deducted_seconds',
        r'uncovered_seconds',
        r'deadline_at',
        r'created_at',
      },
      listKeys: {},
      context: r'CallDetail',
    );
    return CallDetail(
      id: _$values[r'id'].decodeFormString(context: r'CallDetail.id'),
      characterId: _$values[r'character_id'].decodeFormString(
        context: r'CallDetail.character_id',
      ),
      status: _i4.CallDetailStatusModel.fromForm(
        _$values[r'status'],
        explode: explode,
      ),
      endReason: _$values[r'end_reason'].decodeFormNullableString(
        context: r'CallDetail.end_reason',
      ),
      viduEndReason: _$values[r'vidu_end_reason'].decodeFormNullableString(
        context: r'CallDetail.vidu_end_reason',
      ),
      billedSeconds: _$values[r'billed_seconds'].decodeFormNullableInt(
        context: r'CallDetail.billed_seconds',
      ),
      deductedSeconds: _$values[r'deducted_seconds'].decodeFormInt(
        context: r'CallDetail.deducted_seconds',
      ),
      uncoveredSeconds: _$values[r'uncovered_seconds'].decodeFormInt(
        context: r'CallDetail.uncovered_seconds',
      ),
      deadlineAt: _$values[r'deadline_at'].decodeFormNullableDateTime(
        context: r'CallDetail.deadline_at',
      ),
      createdAt: _$values[r'created_at'].decodeFormDateTime(
        context: r'CallDetail.created_at',
      ),
    );
  }

  final _i3.String id;

  final _i3.String characterId;

  final _i4.CallDetailStatusModel status;

  /// 服务端记录的结束原因（PRD §9 END-01..10）：`user_end`、`quota_exhausted`、`max_duration`、`client_not_joined`、`client_lost`、`connection_interrupted`、`platform_end`、`banned`、`server_restart`、`platform_unavailable`。
  final _i3.String? endReason;

  /// 平台给出的原始结束原因（仅 `platform_end` 时可能有）。
  final _i3.String? viduEndReason;

  /// 平台确认的实际计费秒数；结算完成前为 null。
  final _i3.int? billedSeconds;

  final _i3.int deductedSeconds;

  /// 超出冻结加可用的部分，由运营方承担（QUOTA-06）。
  final _i3.int uncoveredSeconds;

  final _i3.DateTime? deadlineAt;

  final _i3.DateTime createdAt;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'character_id': this.characterId,
    r'status': this.status.toJson(),
    r'end_reason': this.endReason,
    r'vidu_end_reason': this.viduEndReason,
    r'billed_seconds': this.billedSeconds,
    r'deducted_seconds': this.deductedSeconds,
    r'uncovered_seconds': this.uncoveredSeconds,
    r'deadline_at': this.deadlineAt?.toTimeZonedIso8601String(),
    r'created_at': this.createdAt.toTimeZonedIso8601String(),
  };

  CallDetail Function({
    _i3.String? id,
    _i3.String? characterId,
    _i4.CallDetailStatusModel? status,
    _i3.String? endReason,
    _i3.String? viduEndReason,
    _i3.int? billedSeconds,
    _i3.int? deductedSeconds,
    _i3.int? uncoveredSeconds,
    _i3.DateTime? deadlineAt,
    _i3.DateTime? createdAt,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.String? id,
      _i3.String? characterId,
      _i4.CallDetailStatusModel? status,
      _i3.Object? endReason = _sentinel,
      _i3.Object? viduEndReason = _sentinel,
      _i3.Object? billedSeconds = _sentinel,
      _i3.int? deductedSeconds,
      _i3.int? uncoveredSeconds,
      _i3.Object? deadlineAt = _sentinel,
      _i3.DateTime? createdAt,
    }) => CallDetail(
      id: id ?? this.id,
      characterId: characterId ?? this.characterId,
      status: status ?? this.status,
      endReason: _i3.identical(endReason, _sentinel)
          ? this.endReason
          : (endReason as _i3.String?),
      viduEndReason: _i3.identical(viduEndReason, _sentinel)
          ? this.viduEndReason
          : (viduEndReason as _i3.String?),
      billedSeconds: _i3.identical(billedSeconds, _sentinel)
          ? this.billedSeconds
          : (billedSeconds as _i3.int?),
      deductedSeconds: deductedSeconds ?? this.deductedSeconds,
      uncoveredSeconds: uncoveredSeconds ?? this.uncoveredSeconds,
      deadlineAt: _i3.identical(deadlineAt, _sentinel)
          ? this.deadlineAt
          : (deadlineAt as _i3.DateTime?),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CallDetail &&
        other.id == this.id &&
        other.characterId == this.characterId &&
        other.status == this.status &&
        other.endReason == this.endReason &&
        other.viduEndReason == this.viduEndReason &&
        other.billedSeconds == this.billedSeconds &&
        other.deductedSeconds == this.deductedSeconds &&
        other.uncoveredSeconds == this.uncoveredSeconds &&
        other.deadlineAt == this.deadlineAt &&
        other.createdAt == this.createdAt;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.id,
      this.characterId,
      this.status,
      this.endReason,
      this.viduEndReason,
      this.billedSeconds,
      this.deductedSeconds,
      this.uncoveredSeconds,
      this.deadlineAt,
      this.createdAt,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'id'] = _i1.PropertyValue.scalar(this.id);
    _$result[r'character_id'] = _i1.PropertyValue.scalar(this.characterId);
    _$result[r'status'] = _i1.PropertyValue.scalar(this.status.toJson());
    if (this.endReason != null) {
      _$result[r'end_reason'] = _i1.PropertyValue.scalar(this.endReason!);
    }
    if (this.viduEndReason != null) {
      _$result[r'vidu_end_reason'] = _i1.PropertyValue.scalar(
        this.viduEndReason!,
      );
    }
    if (this.billedSeconds != null) {
      _$result[r'billed_seconds'] = _i1.PropertyValue.scalar(
        this.billedSeconds!.toString(),
      );
    }
    _$result[r'deducted_seconds'] = _i1.PropertyValue.scalar(
      this.deductedSeconds.toString(),
    );
    _$result[r'uncovered_seconds'] = _i1.PropertyValue.scalar(
      this.uncoveredSeconds.toString(),
    );
    if (this.deadlineAt != null) {
      _$result[r'deadline_at'] = _i1.PropertyValue.scalar(
        this.deadlineAt!.toTimeZonedIso8601String(),
      );
    }
    _$result[r'created_at'] = _i1.PropertyValue.scalar(
      this.createdAt.toTimeZonedIso8601String(),
    );
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode CallDetail: complex types cannot be URI-encoded',
    );
  }
}
