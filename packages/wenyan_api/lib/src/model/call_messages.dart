// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i6;
import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i5;
import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/call_messages_messages_array_model.dart'
    as _i4;

@_i2.immutable
class CallMessages extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CallMessages({required this.messages, required this.nextCursor});

  factory CallMessages.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    throw _i1.SimpleDecodingException(
      r'Simple encoding not supported for CallMessages: contains complex types',
    );
  }

  factory CallMessages.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CallMessages');
    return CallMessages(
      messages: _$map[r'messages']
          .decodeJsonList<_i3.Object?>(context: r'CallMessages.messages')
          .map(_i4.CallMessagesMessagesArrayModel.fromJson)
          .toList(),
      nextCursor: _$map[r'next_cursor'].decodeJsonNullableString(
        context: r'CallMessages.next_cursor',
      ),
    );
  }

  factory CallMessages.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    throw _i1.FormDecodingException(
      r'Form encoding not supported for CallMessages: contains complex types',
    );
  }

  final _i3.List<_i4.CallMessagesMessagesArrayModel> messages;

  /// 下一页的 `after` 值；没有更多时为 null。
  final _i3.String? nextCursor;

  @_i3.override
  _i3.Object? toJson() => {
    r'messages': this.messages.map((e) => e.toJson()).toList(),
    r'next_cursor': this.nextCursor,
  };

  CallMessages Function({
    _i3.List<_i4.CallMessagesMessagesArrayModel>? messages,
    _i3.String? nextCursor,
  })
  get copyWith {
    const _i3.Object _sentinel = _i3.Object();
    return ({
      _i3.List<_i4.CallMessagesMessagesArrayModel>? messages,
      _i3.Object? nextCursor = _sentinel,
    }) => CallMessages(
      messages: messages ?? this.messages,
      nextCursor: _i3.identical(nextCursor, _sentinel)
          ? this.nextCursor
          : (nextCursor as _i3.String?),
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i5.DeepCollectionEquality();
    return other is CallMessages &&
        _$deepEquals.equals(other.messages, this.messages) &&
        other.nextCursor == this.nextCursor;
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i5.DeepCollectionEquality();
    return _i3.Object.hashAll([
      deepEquals.hash(this.messages),
      this.nextCursor,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) => throw _i1.EncodingException(
    r'parameterProperties not supported for CallMessages: contains complex types',
  );

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i6.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode CallMessages: complex types cannot be URI-encoded',
    );
  }
}
