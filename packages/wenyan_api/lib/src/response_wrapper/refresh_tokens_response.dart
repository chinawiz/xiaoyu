// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/error.dart' as _i4;
import 'package:wenyan_api/src/model/tokens.dart' as _i2;

sealed class RefreshTokensResponse {
  const RefreshTokensResponse();
}

@_i1.immutable
class RefreshTokensResponse200 extends RefreshTokensResponse {
  const RefreshTokensResponse200({required this.body});

  final _i2.Tokens body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RefreshTokensResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RefreshTokensResponse400 extends RefreshTokensResponse {
  const RefreshTokensResponse400({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RefreshTokensResponse400 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RefreshTokensResponse401 extends RefreshTokensResponse {
  const RefreshTokensResponse401({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RefreshTokensResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RefreshTokensResponse415 extends RefreshTokensResponse {
  const RefreshTokensResponse415({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RefreshTokensResponse415 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RefreshTokensResponse500 extends RefreshTokensResponse {
  const RefreshTokensResponse500({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RefreshTokensResponse500 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
