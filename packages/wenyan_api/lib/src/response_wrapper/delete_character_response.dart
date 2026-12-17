// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/error.dart' as _i3;

sealed class DeleteCharacterResponse {
  const DeleteCharacterResponse();
}

@_i1.immutable
class DeleteCharacterResponse204 extends DeleteCharacterResponse {
  const DeleteCharacterResponse204();

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCharacterResponse204;
  }

  @_i2.override
  _i2.int get hashCode => this.runtimeType.hashCode;
}

@_i1.immutable
class DeleteCharacterResponse401 extends DeleteCharacterResponse {
  const DeleteCharacterResponse401({required this.body});

  final _i3.Error body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCharacterResponse401 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCharacterResponse404 extends DeleteCharacterResponse {
  const DeleteCharacterResponse404({required this.body});

  final _i3.Error body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCharacterResponse404 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCharacterResponse500 extends DeleteCharacterResponse {
  const DeleteCharacterResponse500({required this.body});

  final _i3.Error body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCharacterResponse500 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}
