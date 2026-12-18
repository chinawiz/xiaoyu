// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

/// 直连声网的入会信息；平台受理后才有。四个字段全为字符串，`user_id` 保持平台签名时的精确形式（客户端以该字符串入会，不得解析成数字）。
@_i2.immutable
class $RawCallRtcModel extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const $RawCallRtcModel({
    required this.appId,
    required this.channelId,
    required this.userId,
    required this.token,
  });

  factory $RawCallRtcModel.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'app_id', r'channel_id', r'user_id', r'token'},
      listKeys: {},
      context: r'$RawCallRtcModel',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return $RawCallRtcModel(
      appId: _$values[r'app_id'].decodeSimpleString(
        context: r'$RawCallRtcModel.app_id',
      ),
      channelId: _$values[r'channel_id'].decodeSimpleString(
        context: r'$RawCallRtcModel.channel_id',
      ),
      userId: _$values[r'user_id'].decodeSimpleString(
        context: r'$RawCallRtcModel.user_id',
      ),
      token: _$values[r'token'].decodeSimpleString(
        context: r'$RawCallRtcModel.token',
      ),
    );
  }

  factory $RawCallRtcModel.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'$RawCallRtcModel');
    return $RawCallRtcModel(
      appId: _$map[r'app_id'].decodeJsonString(
        context: r'$RawCallRtcModel.app_id',
      ),
      channelId: _$map[r'channel_id'].decodeJsonString(
        context: r'$RawCallRtcModel.channel_id',
      ),
      userId: _$map[r'user_id'].decodeJsonString(
        context: r'$RawCallRtcModel.user_id',
      ),
      token: _$map[r'token'].decodeJsonString(
        context: r'$RawCallRtcModel.token',
      ),
    );
  }

  factory $RawCallRtcModel.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'app_id', r'channel_id', r'user_id', r'token'},
      listKeys: {},
      context: r'$RawCallRtcModel',
    );
    return $RawCallRtcModel(
      appId: _$values[r'app_id'].decodeFormString(
        context: r'$RawCallRtcModel.app_id',
      ),
      channelId: _$values[r'channel_id'].decodeFormString(
        context: r'$RawCallRtcModel.channel_id',
      ),
      userId: _$values[r'user_id'].decodeFormString(
        context: r'$RawCallRtcModel.user_id',
      ),
      token: _$values[r'token'].decodeFormString(
        context: r'$RawCallRtcModel.token',
      ),
    );
  }

  final _i3.String appId;

  final _i3.String channelId;

  final _i3.String userId;

  final _i3.String token;

  @_i3.override
  _i3.Object? toJson() => {
    r'app_id': this.appId,
    r'channel_id': this.channelId,
    r'user_id': this.userId,
    r'token': this.token,
  };

  $RawCallRtcModel Function({
    _i3.String? appId,
    _i3.String? channelId,
    _i3.String? userId,
    _i3.String? token,
  })
  get copyWith {
    return ({
      _i3.String? appId,
      _i3.String? channelId,
      _i3.String? userId,
      _i3.String? token,
    }) => $RawCallRtcModel(
      appId: appId ?? this.appId,
      channelId: channelId ?? this.channelId,
      userId: userId ?? this.userId,
      token: token ?? this.token,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is $RawCallRtcModel &&
        other.appId == this.appId &&
        other.channelId == this.channelId &&
        other.userId == this.userId &&
        other.token == this.token;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.appId,
      this.channelId,
      this.userId,
      this.token,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'app_id'] = _i1.PropertyValue.scalar(this.appId);
    _$result[r'channel_id'] = _i1.PropertyValue.scalar(this.channelId);
    _$result[r'user_id'] = _i1.PropertyValue.scalar(this.userId);
    _$result[r'token'] = _i1.PropertyValue.scalar(this.token);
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
      r'Cannot uriEncode $RawCallRtcModel: complex types cannot be URI-encoded',
    );
  }
}

typedef CallRtcModel = $RawCallRtcModel?;
