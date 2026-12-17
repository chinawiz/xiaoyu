// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/official_character_entry.dart' as _i4;

@_i2.immutable
class OfficialCharacterCatalog extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const OfficialCharacterCatalog({required this.version, required this.items});

  factory OfficialCharacterCatalog.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for OfficialCharacterCatalog: contains complex types',
    );
  }

  factory OfficialCharacterCatalog.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'OfficialCharacterCatalog');
    return OfficialCharacterCatalog(
      version: _$map[r'version'].decodeJsonString(
        context: r'OfficialCharacterCatalog.version',
      ),
      items: _$map[r'items']
          .decodeJsonList<_i3.Object?>(
            context: r'OfficialCharacterCatalog.items',
          )
          .map(_i4.OfficialCharacterEntry.fromJson)
          .toList(),
    );
  }

  factory OfficialCharacterCatalog.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for OfficialCharacterCatalog: contains complex types',
    );
  }

  /// 目录版本。
  final _i3.String version;

  final _i3.List<_i4.OfficialCharacterEntry> items;

  @_i3.override
  _i3.Object? toJson() => {
    r'version': this.version,
    r'items': this.items.map((e) => e.toJson()).toList(),
  };

  OfficialCharacterCatalog Function({
    _i3.String? version,
    _i3.List<_i4.OfficialCharacterEntry>? items,
  })
  get copyWith {
    return ({
      _i3.String? version,
      _i3.List<_i4.OfficialCharacterEntry>? items,
    }) => OfficialCharacterCatalog(
      version: version ?? this.version,
      items: items ?? this.items,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is OfficialCharacterCatalog &&
        other.version == this.version &&
        _$deepEquals.equals(other.items, this.items);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return _i3.Object.hashAll([this.version, deepEquals.hash(this.items)]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for OfficialCharacterCatalog: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode OfficialCharacterCatalog: complex types cannot be URI-encoded',
    );
  }
}
