// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/stored_image_format_model.dart' as _i4;

@_i2.immutable
class StoredImage extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const StoredImage({
    required this.id,
    required this.format,
    required this.byteSize,
  });

  factory StoredImage.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'id', r'format', r'byte_size'},
      listKeys: {},
      context: r'StoredImage',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return StoredImage(
      id: _$values[r'id'].decodeSimpleString(context: r'StoredImage.id'),
      format: _i4.StoredImageFormatModel.fromSimple(
        _$values[r'format'],
        explode: explode,
      ),
      byteSize: _$values[r'byte_size'].decodeSimpleInt(
        context: r'StoredImage.byte_size',
      ),
    );
  }

  factory StoredImage.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'StoredImage');
    return StoredImage(
      id: _$map[r'id'].decodeJsonString(context: r'StoredImage.id'),
      format: _i4.StoredImageFormatModel.fromJson(_$map[r'format']),
      byteSize: _$map[r'byte_size'].decodeJsonInt(
        context: r'StoredImage.byte_size',
      ),
    );
  }

  factory StoredImage.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'id', r'format', r'byte_size'},
      listKeys: {},
      context: r'StoredImage',
    );
    return StoredImage(
      id: _$values[r'id'].decodeFormString(context: r'StoredImage.id'),
      format: _i4.StoredImageFormatModel.fromForm(
        _$values[r'format'],
        explode: explode,
      ),
      byteSize: _$values[r'byte_size'].decodeFormInt(
        context: r'StoredImage.byte_size',
      ),
    );
  }

  /// 服务端分配的原图标识，创建形象与角色引用都用它。
  final _i3.String id;

  /// 按文件头认定的实际格式。
  final _i4.StoredImageFormatModel format;

  /// 剥离元数据后实际存储的字节数。
  final _i3.int byteSize;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'format': this.format.toJson(),
    r'byte_size': this.byteSize,
  };

  StoredImage Function({
    _i3.String? id,
    _i4.StoredImageFormatModel? format,
    _i3.int? byteSize,
  })
  get copyWith {
    return ({
      _i3.String? id,
      _i4.StoredImageFormatModel? format,
      _i3.int? byteSize,
    }) => StoredImage(
      id: id ?? this.id,
      format: format ?? this.format,
      byteSize: byteSize ?? this.byteSize,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is StoredImage &&
        other.id == this.id &&
        other.format == this.format &&
        other.byteSize == this.byteSize;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.id, this.format, this.byteSize]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'id'] = _i1.PropertyValue.scalar(this.id);
    _$result[r'format'] = _i1.PropertyValue.scalar(this.format.toJson());
    _$result[r'byte_size'] = _i1.PropertyValue.scalar(this.byteSize.toString());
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
      r'Cannot uriEncode StoredImage: complex types cannot be URI-encoded',
    );
  }
}
