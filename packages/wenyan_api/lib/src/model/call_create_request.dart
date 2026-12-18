// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class CallCreateRequest extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CallCreateRequest({
    required this.characterId,
    required this.idempotencyKey,
  });

  factory CallCreateRequest.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'character_id', r'idempotency_key'},
      listKeys: {},
      context: r'CallCreateRequest',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return CallCreateRequest(
      characterId: _$values[r'character_id'].decodeSimpleString(
        context: r'CallCreateRequest.character_id',
      ),
      idempotencyKey: _$values[r'idempotency_key'].decodeSimpleString(
        context: r'CallCreateRequest.idempotency_key',
      ),
    );
  }

  factory CallCreateRequest.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CallCreateRequest');
    return CallCreateRequest(
      characterId: _$map[r'character_id'].decodeJsonString(
        context: r'CallCreateRequest.character_id',
      ),
      idempotencyKey: _$map[r'idempotency_key'].decodeJsonString(
        context: r'CallCreateRequest.idempotency_key',
      ),
    );
  }

  factory CallCreateRequest.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'character_id', r'idempotency_key'},
      listKeys: {},
      context: r'CallCreateRequest',
    );
    return CallCreateRequest(
      characterId: _$values[r'character_id'].decodeFormString(
        context: r'CallCreateRequest.character_id',
      ),
      idempotencyKey: _$values[r'idempotency_key'].decodeFormString(
        context: r'CallCreateRequest.idempotency_key',
      ),
    );
  }

  /// 发起通话的角色，必须是当前账号自己的角色。
  final _i3.String characterId;

  /// 客户端生成的幂等键（如 UUID）。创建请求不自动重试；网络超时后用同一个键重发，服务端返回同一通通话（CALL-15）。
  final _i3.String idempotencyKey;

  @_i3.override
  _i3.Object? toJson() => {
    r'character_id': this.characterId,
    r'idempotency_key': this.idempotencyKey,
  };

  CallCreateRequest Function({
    _i3.String? characterId,
    _i3.String? idempotencyKey,
  })
  get copyWith {
    return ({_i3.String? characterId, _i3.String? idempotencyKey}) =>
        CallCreateRequest(
          characterId: characterId ?? this.characterId,
          idempotencyKey: idempotencyKey ?? this.idempotencyKey,
        );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CallCreateRequest &&
        other.characterId == this.characterId &&
        other.idempotencyKey == this.idempotencyKey;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.characterId, this.idempotencyKey]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'character_id'] = _i1.PropertyValue.scalar(this.characterId);
    _$result[r'idempotency_key'] = _i1.PropertyValue.scalar(
      this.idempotencyKey,
    );
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i4.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode CallCreateRequest: complex types cannot be URI-encoded',
    );
  }
}
