// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i4;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;

@_i2.immutable
class CallTicket extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const CallTicket({required this.ticket, required this.ticketExpiresAt});

  factory CallTicket.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {r'ticket', r'ticket_expires_at'},
      listKeys: {},
      context: r'CallTicket',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return CallTicket(
      ticket: _$values[r'ticket'].decodeSimpleString(
        context: r'CallTicket.ticket',
      ),
      ticketExpiresAt: _$values[r'ticket_expires_at'].decodeSimpleDateTime(
        context: r'CallTicket.ticket_expires_at',
      ),
    );
  }

  factory CallTicket.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'CallTicket');
    return CallTicket(
      ticket: _$map[r'ticket'].decodeJsonString(context: r'CallTicket.ticket'),
      ticketExpiresAt: _$map[r'ticket_expires_at'].decodeJsonDateTime(
        context: r'CallTicket.ticket_expires_at',
      ),
    );
  }

  factory CallTicket.fromForm(_i3.String? value, {required _i3.bool explode}) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {r'ticket', r'ticket_expires_at'},
      listKeys: {},
      context: r'CallTicket',
    );
    return CallTicket(
      ticket: _$values[r'ticket'].decodeFormString(
        context: r'CallTicket.ticket',
      ),
      ticketExpiresAt: _$values[r'ticket_expires_at'].decodeFormDateTime(
        context: r'CallTicket.ticket_expires_at',
      ),
    );
  }

  /// 一次性通话凭证，控制通道握手时放在请求头，60 秒内有效（CALL-19）。
  final _i3.String ticket;

  final _i3.DateTime ticketExpiresAt;

  @_i3.override
  _i3.Object? toJson() => {
    r'ticket': this.ticket,
    r'ticket_expires_at': this.ticketExpiresAt.toTimeZonedIso8601String(),
  };

  CallTicket Function({_i3.String? ticket, _i3.DateTime? ticketExpiresAt})
  get copyWith {
    return ({_i3.String? ticket, _i3.DateTime? ticketExpiresAt}) => CallTicket(
      ticket: ticket ?? this.ticket,
      ticketExpiresAt: ticketExpiresAt ?? this.ticketExpiresAt,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CallTicket &&
        other.ticket == this.ticket &&
        other.ticketExpiresAt == this.ticketExpiresAt;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([this.ticket, this.ticketExpiresAt]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'ticket'] = _i1.PropertyValue.scalar(this.ticket);
    _$result[r'ticket_expires_at'] = _i1.PropertyValue.scalar(
      this.ticketExpiresAt.toTimeZonedIso8601String(),
    );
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
      r'Cannot uriEncode CallTicket: complex types cannot be URI-encoded',
    );
  }
}
