// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/call_messages.dart' as _i2;
import 'package:wenyan_api/src/model/error.dart' as _i4;

sealed class ListCallMessagesResponse {
  const ListCallMessagesResponse();
}

@_i1.immutable
class ListCallMessagesResponse200 extends ListCallMessagesResponse {
  const ListCallMessagesResponse200({required this.body});

  final _i2.CallMessages body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListCallMessagesResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class ListCallMessagesResponse401 extends ListCallMessagesResponse {
  const ListCallMessagesResponse401({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListCallMessagesResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class ListCallMessagesResponse404 extends ListCallMessagesResponse {
  const ListCallMessagesResponse404({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListCallMessagesResponse404 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class ListCallMessagesResponse500 extends ListCallMessagesResponse {
  const ListCallMessagesResponse500({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListCallMessagesResponse500 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
