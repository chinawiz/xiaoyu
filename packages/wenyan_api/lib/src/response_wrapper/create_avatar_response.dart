// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/created_avatar.dart' as _i2;
import 'package:wenyan_api/src/model/error.dart' as _i4;

sealed class CreateAvatarResponse {
  const CreateAvatarResponse();
}

@_i1.immutable
class CreateAvatarResponse200 extends CreateAvatarResponse {
  const CreateAvatarResponse200({required this.body});

  final _i2.CreatedAvatar body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CreateAvatarResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class CreateAvatarResponse400 extends CreateAvatarResponse {
  const CreateAvatarResponse400({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CreateAvatarResponse400 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class CreateAvatarResponse401 extends CreateAvatarResponse {
  const CreateAvatarResponse401({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CreateAvatarResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class CreateAvatarResponse415 extends CreateAvatarResponse {
  const CreateAvatarResponse415({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CreateAvatarResponse415 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class CreateAvatarResponse500 extends CreateAvatarResponse {
  const CreateAvatarResponse500({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CreateAvatarResponse500 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class CreateAvatarResponse503 extends CreateAvatarResponse {
  const CreateAvatarResponse503({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is CreateAvatarResponse503 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
