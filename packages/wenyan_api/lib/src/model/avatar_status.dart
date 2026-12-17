// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/avatar_status_status_model.dart' as _i4;

@_i2.immutable
class AvatarStatus extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const AvatarStatus({
    required this.avatarId,
    required this.status,
    required this.failureReason,
  });

  factory AvatarStatus.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'avatar_id', r'status', r'failure_reason'},
      listKeys: {},
      context: r'AvatarStatus',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return AvatarStatus(
      avatarId: _$values[r'avatar_id'].decodeSimpleString(
        context: r'AvatarStatus.avatar_id',
      ),
      status: _i4.AvatarStatusStatusModel.fromSimple(
        _$values[r'status'],
        explode: explode,
      ),
      failureReason: _$values[r'failure_reason'].decodeSimpleNullableString(
        context: r'AvatarStatus.failure_reason',
      ),
    );
  }

  factory AvatarStatus.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'AvatarStatus');
    return AvatarStatus(
      avatarId: _$map[r'avatar_id'].decodeJsonString(
        context: r'AvatarStatus.avatar_id',
      ),
      status: _i4.AvatarStatusStatusModel.fromJson(_$map[r'status']),
      failureReason: _$map[r'failure_reason'].decodeJsonNullableString(
        context: r'AvatarStatus.failure_reason',
      ),
    );
  }

  factory AvatarStatus.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'avatar_id', r'status', r'failure_reason'},
      listKeys: {},
      context: r'AvatarStatus',
    );
    return AvatarStatus(
      avatarId: _$values[r'avatar_id'].decodeFormString(
        context: r'AvatarStatus.avatar_id',
      ),
      status: _i4.AvatarStatusStatusModel.fromForm(
        _$values[r'status'],
        explode: explode,
      ),
      failureReason: _$values[r'failure_reason'].decodeFormNullableString(
        context: r'AvatarStatus.failure_reason',
      ),
    );
  }

  final _i3.String avatarId;

  /// created/processing 继续轮询；success/failed 已定局。
  final _i4.AvatarStatusStatusModel status;

  /// 平台给的失败原因；没有失败或没有给出时为 `null`。
  final _i3.String? failureReason;

  @_i3.override
  _i3.Object? toJson() => {
    r'avatar_id': this.avatarId,
    r'status': this.status.toJson(),
    r'failure_reason': this.failureReason,
  };

  AvatarStatus Function({
    _i3.String? avatarId,
    _i4.AvatarStatusStatusModel? status,
    _i3.String? failureReason,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.String? avatarId,
      _i4.AvatarStatusStatusModel? status,
      _i3.Object? failureReason = _sentinel,
    }) => AvatarStatus(
      avatarId: avatarId ?? this.avatarId,
      status: status ?? this.status,
      failureReason: _i3.identical(failureReason, _sentinel)
          ? this.failureReason
          : (failureReason as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is AvatarStatus &&
        other.avatarId == this.avatarId &&
        other.status == this.status &&
        other.failureReason == this.failureReason;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.avatarId, this.status, this.failureReason]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'avatar_id'] = _i1.PropertyValue.scalar(this.avatarId);
    _$result[r'status'] = _i1.PropertyValue.scalar(this.status.toJson());
    if (this.failureReason != null) {
      _$result[r'failure_reason'] = _i1.PropertyValue.scalar(
        this.failureReason!,
      );
    }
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
      r'Cannot uriEncode AvatarStatus: complex types cannot be URI-encoded',
    );
  }
}
