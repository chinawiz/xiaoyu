// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class AvatarCreate extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const AvatarCreate({required this.imageId});

  factory AvatarCreate.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'image_id'},
      listKeys: {},
      context: r'AvatarCreate',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return AvatarCreate(
      imageId: _$values[r'image_id'].decodeSimpleString(
        context: r'AvatarCreate.image_id',
      ),
    );
  }

  factory AvatarCreate.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'AvatarCreate');
    return AvatarCreate(
      imageId: _$map[r'image_id'].decodeJsonString(
        context: r'AvatarCreate.image_id',
      ),
    );
  }

  factory AvatarCreate.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'image_id'},
      listKeys: {},
      context: r'AvatarCreate',
    );
    return AvatarCreate(
      imageId: _$values[r'image_id'].decodeFormString(
        context: r'AvatarCreate.image_id',
      ),
    );
  }

  /// 本账号已上传原图的标识（`POST /v1/images` 响应里的 `id`）。
  final _i3.String imageId;

  @_i3.override
  _i3.Object? toJson() => {r'image_id': this.imageId};

  AvatarCreate Function({_i3.String? imageId}) get copyWith {
    return ({_i3.String? imageId}) =>
        AvatarCreate(imageId: imageId ?? this.imageId);
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is AvatarCreate && other.imageId == this.imageId;
  }

  @_i3.override
  _i3.int get hashCode => this.imageId.hashCode;

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'image_id'] = _i1.PropertyValue.scalar(this.imageId);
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
      r'Cannot uriEncode AvatarCreate: complex types cannot be URI-encoded',
    );
  }
}
