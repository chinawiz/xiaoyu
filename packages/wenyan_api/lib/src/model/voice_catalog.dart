// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/voice_catalog_entry.dart' as _i4;

@_i2.immutable
class VoiceCatalog extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const VoiceCatalog({required this.version, required this.voices});

  factory VoiceCatalog.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for VoiceCatalog: contains complex types',
    );
  }

  factory VoiceCatalog.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'VoiceCatalog');
    return VoiceCatalog(
      version: _$map[r'version'].decodeJsonString(
        context: r'VoiceCatalog.version',
      ),
      voices: _$map[r'voices']
          .decodeJsonList<_i3.Object?>(context: r'VoiceCatalog.voices')
          .map(_i4.VoiceCatalogEntry.fromJson)
          .toList(),
    );
  }

  factory VoiceCatalog.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for VoiceCatalog: contains complex types',
    );
  }

  /// 目录版本；服务端调整目录时它会变化，客户端可以据此刷新缓存。
  final _i3.String version;

  final _i3.List<_i4.VoiceCatalogEntry> voices;

  @_i3.override
  _i3.Object? toJson() => {
    r'version': this.version,
    r'voices': this.voices.map((e) => e.toJson()).toList(),
  };

  VoiceCatalog Function({
    _i3.String? version,
    _i3.List<_i4.VoiceCatalogEntry>? voices,
  })
  get copyWith {
    return ({_i3.String? version, _i3.List<_i4.VoiceCatalogEntry>? voices}) =>
        VoiceCatalog(
          version: version ?? this.version,
          voices: voices ?? this.voices,
        );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is VoiceCatalog &&
        other.version == this.version &&
        _$deepEquals.equals(other.voices, this.voices);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return _i3.Object.hashAll([this.version, deepEquals.hash(this.voices)]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for VoiceCatalog: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode VoiceCatalog: complex types cannot be URI-encoded',
    );
  }
}
