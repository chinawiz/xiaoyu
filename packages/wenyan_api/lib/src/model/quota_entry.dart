// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/quota_entry_kind_model.dart' as _i4;

@_i2.immutable
class QuotaEntry extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const QuotaEntry({
    required this.id,
    required this.deltaSeconds,
    required this.balanceAfterSeconds,
    required this.kind,
    required this.createdAt,
    this.callId,
    this.reason,
  });

  factory QuotaEntry.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {
        r'id',
        r'delta_seconds',
        r'balance_after_seconds',
        r'kind',
        r'call_id',
        r'reason',
        r'created_at',
      },
      listKeys: {},
      context: r'QuotaEntry',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return QuotaEntry(
      id: _$values[r'id'].decodeSimpleInt(context: r'QuotaEntry.id'),
      deltaSeconds: _$values[r'delta_seconds'].decodeSimpleInt(
        context: r'QuotaEntry.delta_seconds',
      ),
      balanceAfterSeconds: _$values[r'balance_after_seconds'].decodeSimpleInt(
        context: r'QuotaEntry.balance_after_seconds',
      ),
      kind: _i4.QuotaEntryKindModel.fromSimple(
        _$values[r'kind'],
        explode: explode,
      ),
      callId: _$values[r'call_id'].decodeSimpleNullableString(
        context: r'QuotaEntry.call_id',
      ),
      reason: _$values[r'reason'].decodeSimpleNullableString(
        context: r'QuotaEntry.reason',
      ),
      createdAt: _$values[r'created_at'].decodeSimpleDateTime(
        context: r'QuotaEntry.created_at',
      ),
    );
  }

  factory QuotaEntry.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'QuotaEntry');
    return QuotaEntry(
      id: _$map[r'id'].decodeJsonInt(context: r'QuotaEntry.id'),
      deltaSeconds: _$map[r'delta_seconds'].decodeJsonInt(
        context: r'QuotaEntry.delta_seconds',
      ),
      balanceAfterSeconds: _$map[r'balance_after_seconds'].decodeJsonInt(
        context: r'QuotaEntry.balance_after_seconds',
      ),
      kind: _i4.QuotaEntryKindModel.fromJson(_$map[r'kind']),
      callId: _$map[r'call_id'].decodeJsonNullableString(
        context: r'QuotaEntry.call_id',
      ),
      reason: _$map[r'reason'].decodeJsonNullableString(
        context: r'QuotaEntry.reason',
      ),
      createdAt: _$map[r'created_at'].decodeJsonDateTime(
        context: r'QuotaEntry.created_at',
      ),
    );
  }

  factory QuotaEntry.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {
        r'id',
        r'delta_seconds',
        r'balance_after_seconds',
        r'kind',
        r'call_id',
        r'reason',
        r'created_at',
      },
      listKeys: {},
      context: r'QuotaEntry',
    );
    return QuotaEntry(
      id: _$values[r'id'].decodeFormInt(context: r'QuotaEntry.id'),
      deltaSeconds: _$values[r'delta_seconds'].decodeFormInt(
        context: r'QuotaEntry.delta_seconds',
      ),
      balanceAfterSeconds: _$values[r'balance_after_seconds'].decodeFormInt(
        context: r'QuotaEntry.balance_after_seconds',
      ),
      kind: _i4.QuotaEntryKindModel.fromForm(
        _$values[r'kind'],
        explode: explode,
      ),
      callId: _$values[r'call_id'].decodeFormNullableString(
        context: r'QuotaEntry.call_id',
      ),
      reason: _$values[r'reason'].decodeFormNullableString(
        context: r'QuotaEntry.reason',
      ),
      createdAt: _$values[r'created_at'].decodeFormDateTime(
        context: r'QuotaEntry.created_at',
      ),
    );
  }

  /// 流水条目的标识，按时间递增，也是分页游标的依据。
  final _i3.int id;

  /// 这次变动的额度，秒；发放与退回为正，冻结与结算为负。
  ///
  /// **Example**:
  /// ```json
  /// 3600
  /// ```
  final _i3.int deltaSeconds;

  /// 这次变动之后可用额度余额，秒。
  ///
  /// **Example**:
  /// ```json
  /// 7200
  /// ```
  final _i3.int balanceAfterSeconds;

  /// 变动类别：发放、通话冻结、按计费结算、退回冻结、人工调整。
  ///
  /// **Example**:
  /// ```
  /// grant
  /// ```
  final _i4.QuotaEntryKindModel kind;

  /// 关联的通话；与通话无关的变动（如发放）为 `null`。
  final _i3.String? callId;

  /// 面向运营的可读原因；没有时为 `null`。
  final _i3.String? reason;

  /// 变动时间。
  final _i3.DateTime createdAt;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'delta_seconds': this.deltaSeconds,
    r'balance_after_seconds': this.balanceAfterSeconds,
    r'kind': this.kind.toJson(),
    r'call_id': this.callId,
    r'reason': this.reason,
    r'created_at': this.createdAt.toTimeZonedIso8601String(),
  };

  QuotaEntry Function({
    _i3.int? id,
    _i3.int? deltaSeconds,
    _i3.int? balanceAfterSeconds,
    _i4.QuotaEntryKindModel? kind,
    _i3.String? callId,
    _i3.String? reason,
    _i3.DateTime? createdAt,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.int? id,
      _i3.int? deltaSeconds,
      _i3.int? balanceAfterSeconds,
      _i4.QuotaEntryKindModel? kind,
      _i3.Object? callId = _sentinel,
      _i3.Object? reason = _sentinel,
      _i3.DateTime? createdAt,
    }) => QuotaEntry(
      id: id ?? this.id,
      deltaSeconds: deltaSeconds ?? this.deltaSeconds,
      balanceAfterSeconds: balanceAfterSeconds ?? this.balanceAfterSeconds,
      kind: kind ?? this.kind,
      callId: _i3.identical(callId, _sentinel)
          ? this.callId
          : (callId as _i3.String?),
      reason: _i3.identical(reason, _sentinel)
          ? this.reason
          : (reason as _i3.String?),
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is QuotaEntry &&
        other.id == this.id &&
        other.deltaSeconds == this.deltaSeconds &&
        other.balanceAfterSeconds == this.balanceAfterSeconds &&
        other.kind == this.kind &&
        other.callId == this.callId &&
        other.reason == this.reason &&
        other.createdAt == this.createdAt;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.id,
      this.deltaSeconds,
      this.balanceAfterSeconds,
      this.kind,
      this.callId,
      this.reason,
      this.createdAt,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'id'] = _i1.PropertyValue.scalar(this.id.toString());
    _$result[r'delta_seconds'] = _i1.PropertyValue.scalar(
      this.deltaSeconds.toString(),
    );
    _$result[r'balance_after_seconds'] = _i1.PropertyValue.scalar(
      this.balanceAfterSeconds.toString(),
    );
    _$result[r'kind'] = _i1.PropertyValue.scalar(this.kind.toJson());
    if (this.callId != null) {
      _$result[r'call_id'] = _i1.PropertyValue.scalar(this.callId!);
    }
    if (this.reason != null) {
      _$result[r'reason'] = _i1.PropertyValue.scalar(this.reason!);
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
      r'Cannot uriEncode QuotaEntry: complex types cannot be URI-encoded',
    );
  }
}
