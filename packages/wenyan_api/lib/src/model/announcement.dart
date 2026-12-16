// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// 结构是暂定的。
@_i2.immutable
class Announcement extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const Announcement({required this.title, required this.body});

  factory Announcement.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'title', r'body'},
      listKeys: {},
      context: r'Announcement',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return Announcement(
      title: _$values[r'title'].decodeSimpleString(
        context: r'Announcement.title',
      ),
      body: _$values[r'body'].decodeSimpleString(context: r'Announcement.body'),
    );
  }

  factory Announcement.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'Announcement');
    return Announcement(
      title: _$map[r'title'].decodeJsonString(context: r'Announcement.title'),
      body: _$map[r'body'].decodeJsonString(context: r'Announcement.body'),
    );
  }

  factory Announcement.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'title', r'body'},
      listKeys: {},
      context: r'Announcement',
    );
    return Announcement(
      title: _$values[r'title'].decodeFormString(
        context: r'Announcement.title',
      ),
      body: _$values[r'body'].decodeFormString(context: r'Announcement.body'),
    );
  }

  final _i3.String title;

  final _i3.String body;

  @_i3.override
  _i3.Object? toJson() => {r'title': this.title, r'body': this.body};

  Announcement Function({_i3.String? title, _i3.String? body}) get copyWith {
    return ({_i3.String? title, _i3.String? body}) =>
        Announcement(title: title ?? this.title, body: body ?? this.body);
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is Announcement &&
        other.title == this.title &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.title, this.body]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'title'] = _i1.PropertyValue.scalar(this.title);
    _$result[r'body'] = _i1.PropertyValue.scalar(this.body);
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
      r'Cannot uriEncode Announcement: complex types cannot be URI-encoded',
    );
  }
}
