// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/quota_entry.dart' as _i4;

@_i2.immutable
class QuotaEntries extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const QuotaEntries({required this.entries, required this.nextCursor});

  factory QuotaEntries.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for QuotaEntries: contains complex types',
    );
  }

  factory QuotaEntries.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'QuotaEntries');
    return QuotaEntries(
      entries: _$map[r'entries']
          .decodeJsonList<_i3.Object?>(context: r'QuotaEntries.entries')
          .map(_i4.QuotaEntry.fromJson)
          .toList(),
      nextCursor: _$map[r'next_cursor'].decodeJsonNullableString(
        context: r'QuotaEntries.next_cursor',
      ),
    );
  }

  factory QuotaEntries.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for QuotaEntries: contains complex types',
    );
  }

  /// 按时间倒序的一页明细。
  final _i3.List<_i4.QuotaEntry> entries;

  /// 下一页的 `before` 值（更早条目的游标）；没有更早的条目时为 null。
  final _i3.String? nextCursor;

  @_i3.override
  _i3.Object? toJson() => {
    r'entries': this.entries.map((e) => e.toJson()).toList(),
    r'next_cursor': this.nextCursor,
  };

  QuotaEntries Function({
    _i3.List<_i4.QuotaEntry>? entries,
    _i3.String? nextCursor,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.List<_i4.QuotaEntry>? entries,
      _i3.Object? nextCursor = _sentinel,
    }) => QuotaEntries(
      entries: entries ?? this.entries,
      nextCursor: _i3.identical(nextCursor, _sentinel)
          ? this.nextCursor
          : (nextCursor as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is QuotaEntries &&
        _$deepEquals.equals(other.entries, this.entries) &&
        other.nextCursor == this.nextCursor;
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return _i3.Object.hashAll([deepEquals.hash(this.entries), this.nextCursor]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for QuotaEntries: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode QuotaEntries: complex types cannot be URI-encoded',
    );
  }
}
