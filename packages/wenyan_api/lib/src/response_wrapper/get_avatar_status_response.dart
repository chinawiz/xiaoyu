// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/avatar_status.dart' as _i2;
import 'package:wenyan_api/src/model/error.dart' as _i4;

sealed class GetAvatarStatusResponse {
  const GetAvatarStatusResponse();
}

@_i1.immutable
class GetAvatarStatusResponse200 extends GetAvatarStatusResponse {
  const GetAvatarStatusResponse200({required this.body});

  final _i2.AvatarStatus body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetAvatarStatusResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetAvatarStatusResponse401 extends GetAvatarStatusResponse {
  const GetAvatarStatusResponse401({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetAvatarStatusResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetAvatarStatusResponse404 extends GetAvatarStatusResponse {
  const GetAvatarStatusResponse404({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetAvatarStatusResponse404 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetAvatarStatusResponse500 extends GetAvatarStatusResponse {
  const GetAvatarStatusResponse500({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetAvatarStatusResponse500 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetAvatarStatusResponse503 extends GetAvatarStatusResponse {
  const GetAvatarStatusResponse503({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetAvatarStatusResponse503 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
