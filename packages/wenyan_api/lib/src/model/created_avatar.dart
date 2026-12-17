// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/created_avatar_status_model.dart' as _i4;

/// 已受理的资产。`status` 不是就绪：以 `GET /v1/avatars/{id}` 为准（CHAR-03）。
@_i2.immutable
class CreatedAvatar extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CreatedAvatar({required this.avatarId, required this.status});

  factory CreatedAvatar.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'avatar_id', r'status'},
      listKeys: {},
      context: r'CreatedAvatar',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return CreatedAvatar(
      avatarId: _$values[r'avatar_id'].decodeSimpleString(
        context: r'CreatedAvatar.avatar_id',
      ),
      status: _i4.CreatedAvatarStatusModel.fromSimple(
        _$values[r'status'],
        explode: explode,
      ),
    );
  }

  factory CreatedAvatar.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CreatedAvatar');
    return CreatedAvatar(
      avatarId: _$map[r'avatar_id'].decodeJsonString(
        context: r'CreatedAvatar.avatar_id',
      ),
      status: _i4.CreatedAvatarStatusModel.fromJson(_$map[r'status']),
    );
  }

  factory CreatedAvatar.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'avatar_id', r'status'},
      listKeys: {},
      context: r'CreatedAvatar',
    );
    return CreatedAvatar(
      avatarId: _$values[r'avatar_id'].decodeFormString(
        context: r'CreatedAvatar.avatar_id',
      ),
      status: _i4.CreatedAvatarStatusModel.fromForm(
        _$values[r'status'],
        explode: explode,
      ),
    );
  }

  /// 服务端分配的资产标识。
  final _i3.String avatarId;

  /// 受理时的状态，通常是 `created` 或 `processing`。
  final _i4.CreatedAvatarStatusModel status;

  @_i3.override
  _i3.Object? toJson() => {
    r'avatar_id': this.avatarId,
    r'status': this.status.toJson(),
  };

  CreatedAvatar Function({
    _i3.String? avatarId,
    _i4.CreatedAvatarStatusModel? status,
  })
  get copyWith {
    return ({_i3.String? avatarId, _i4.CreatedAvatarStatusModel? status}) =>
        CreatedAvatar(
          avatarId: avatarId ?? this.avatarId,
          status: status ?? this.status,
        );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CreatedAvatar &&
        other.avatarId == this.avatarId &&
        other.status == this.status;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.avatarId, this.status]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'avatar_id'] = _i1.PropertyValue.scalar(this.avatarId);
    _$result[r'status'] = _i1.PropertyValue.scalar(this.status.toJson());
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
      r'Cannot uriEncode CreatedAvatar: complex types cannot be URI-encoded',
    );
  }
}
