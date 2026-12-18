// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/call_messages_messages_array_speaker_model.dart'
    as _i4;

@_i2.immutable
class CallMessagesMessagesArrayModel extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CallMessagesMessagesArrayModel({
    required this.seq,
    required this.speaker,
    required this.content,
  });

  factory CallMessagesMessagesArrayModel.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'seq', r'speaker', r'content'},
      listKeys: {},
      context: r'CallMessagesMessagesArrayModel',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return CallMessagesMessagesArrayModel(
      seq: _$values[r'seq'].decodeSimpleInt(
        context: r'CallMessagesMessagesArrayModel.seq',
      ),
      speaker: _i4.CallMessagesMessagesArraySpeakerModel.fromSimple(
        _$values[r'speaker'],
        explode: explode,
      ),
      content: _$values[r'content'].decodeSimpleString(
        context: r'CallMessagesMessagesArrayModel.content',
      ),
    );
  }

  factory CallMessagesMessagesArrayModel.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CallMessagesMessagesArrayModel');
    return CallMessagesMessagesArrayModel(
      seq: _$map[r'seq'].decodeJsonInt(
        context: r'CallMessagesMessagesArrayModel.seq',
      ),
      speaker: _i4.CallMessagesMessagesArraySpeakerModel.fromJson(
        _$map[r'speaker'],
      ),
      content: _$map[r'content'].decodeJsonString(
        context: r'CallMessagesMessagesArrayModel.content',
      ),
    );
  }

  factory CallMessagesMessagesArrayModel.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'seq', r'speaker', r'content'},
      listKeys: {},
      context: r'CallMessagesMessagesArrayModel',
    );
    return CallMessagesMessagesArrayModel(
      seq: _$values[r'seq'].decodeFormInt(
        context: r'CallMessagesMessagesArrayModel.seq',
      ),
      speaker: _i4.CallMessagesMessagesArraySpeakerModel.fromForm(
        _$values[r'speaker'],
        explode: explode,
      ),
      content: _$values[r'content'].decodeFormString(
        context: r'CallMessagesMessagesArrayModel.content',
      ),
    );
  }

  /// 通话内的转写序号，从 1 起。
  final _i3.int seq;

  final _i4.CallMessagesMessagesArraySpeakerModel speaker;

  final _i3.String content;

  @_i3.override
  _i3.Object? toJson() => {
    r'seq': this.seq,
    r'speaker': this.speaker.toJson(),
    r'content': this.content,
  };

  CallMessagesMessagesArrayModel Function({
    _i3.int? seq,
    _i4.CallMessagesMessagesArraySpeakerModel? speaker,
    _i3.String? content,
  })
  get copyWith {
    return ({
      _i3.int? seq,
      _i4.CallMessagesMessagesArraySpeakerModel? speaker,
      _i3.String? content,
    }) => CallMessagesMessagesArrayModel(
      seq: seq ?? this.seq,
      speaker: speaker ?? this.speaker,
      content: content ?? this.content,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CallMessagesMessagesArrayModel &&
        other.seq == this.seq &&
        other.speaker == this.speaker &&
        other.content == this.content;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.seq, this.speaker, this.content]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'seq'] = _i1.PropertyValue.scalar(this.seq.toString());
    _$result[r'speaker'] = _i1.PropertyValue.scalar(this.speaker.toJson());
    _$result[r'content'] = _i1.PropertyValue.scalar(this.content);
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
      r'Cannot uriEncode CallMessagesMessagesArrayModel: complex types cannot be URI-encoded',
    );
  }
}
