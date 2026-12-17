// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class OfficialCharacterEntry extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const OfficialCharacterEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
  });

  factory OfficialCharacterEntry.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'id', r'name', r'description', r'image_url'},
      listKeys: {},
      context: r'OfficialCharacterEntry',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return OfficialCharacterEntry(
      id: _$values[r'id'].decodeSimpleString(
        context: r'OfficialCharacterEntry.id',
      ),
      name: _$values[r'name'].decodeSimpleString(
        context: r'OfficialCharacterEntry.name',
      ),
      description: _$values[r'description'].decodeSimpleString(
        context: r'OfficialCharacterEntry.description',
      ),
      imageUrl: _$values[r'image_url'].decodeSimpleString(
        context: r'OfficialCharacterEntry.image_url',
      ),
    );
  }

  factory OfficialCharacterEntry.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'OfficialCharacterEntry');
    return OfficialCharacterEntry(
      id: _$map[r'id'].decodeJsonString(context: r'OfficialCharacterEntry.id'),
      name: _$map[r'name'].decodeJsonString(
        context: r'OfficialCharacterEntry.name',
      ),
      description: _$map[r'description'].decodeJsonString(
        context: r'OfficialCharacterEntry.description',
      ),
      imageUrl: _$map[r'image_url'].decodeJsonString(
        context: r'OfficialCharacterEntry.image_url',
      ),
    );
  }

  factory OfficialCharacterEntry.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'id', r'name', r'description', r'image_url'},
      listKeys: {},
      context: r'OfficialCharacterEntry',
    );
    return OfficialCharacterEntry(
      id: _$values[r'id'].decodeFormString(
        context: r'OfficialCharacterEntry.id',
      ),
      name: _$values[r'name'].decodeFormString(
        context: r'OfficialCharacterEntry.name',
      ),
      description: _$values[r'description'].decodeFormString(
        context: r'OfficialCharacterEntry.description',
      ),
      imageUrl: _$values[r'image_url'].decodeFormString(
        context: r'OfficialCharacterEntry.image_url',
      ),
    );
  }

  /// 目录条目标识，新建角色时作为 `official_character_id` 传入。
  final _i3.String id;

  final _i3.String name;

  final _i3.String description;

  /// 预览图地址；还没有预建形象时为空字符串。
  final _i3.String imageUrl;

  @_i3.override
  _i3.Object? toJson() => {
    r'id': this.id,
    r'name': this.name,
    r'description': this.description,
    r'image_url': this.imageUrl,
  };

  OfficialCharacterEntry Function({
    _i3.String? id,
    _i3.String? name,
    _i3.String? description,
    _i3.String? imageUrl,
  })
  get copyWith {
    return ({
      _i3.String? id,
      _i3.String? name,
      _i3.String? description,
      _i3.String? imageUrl,
    }) => OfficialCharacterEntry(
      id: id ?? this.id,
      name: name ?? this.name,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is OfficialCharacterEntry &&
        other.id == this.id &&
        other.name == this.name &&
        other.description == this.description &&
        other.imageUrl == this.imageUrl;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.id,
      this.name,
      this.description,
      this.imageUrl,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'id'] = _i1.PropertyValue.scalar(this.id);
    _$result[r'name'] = _i1.PropertyValue.scalar(this.name);
    _$result[r'description'] = _i1.PropertyValue.scalar(this.description);
    _$result[r'image_url'] = _i1.PropertyValue.scalar(this.imageUrl);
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
      r'Cannot uriEncode OfficialCharacterEntry: complex types cannot be URI-encoded',
    );
  }
}
