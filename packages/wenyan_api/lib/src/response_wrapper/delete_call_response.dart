// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i2;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/error.dart' as _i3;

sealed class DeleteCallResponse {
  const DeleteCallResponse();
}

@_i1.immutable
class DeleteCallResponse204 extends DeleteCallResponse {
  const DeleteCallResponse204();

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCallResponse204;
  }

  @_i2.override
  _i2.int get hashCode => this.runtimeType.hashCode;
}

@_i1.immutable
class DeleteCallResponse401 extends DeleteCallResponse {
  const DeleteCallResponse401({required this.body});

  final _i3.Error body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCallResponse401 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCallResponse404 extends DeleteCallResponse {
  const DeleteCallResponse404({required this.body});

  final _i3.Error body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCallResponse404 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCallResponse409 extends DeleteCallResponse {
  const DeleteCallResponse409({required this.body});

  final _i3.Error body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCallResponse409 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class DeleteCallResponse500 extends DeleteCallResponse {
  const DeleteCallResponse500({required this.body});

  final _i3.Error body;

  @_i2.override
  _i2.bool operator ==(_i2.Object other) {
    if (_i2.identical(this, other)) return true;
    return other is DeleteCallResponse500 && other.body == this.body;
  }

  @_i2.override
  _i2.int get hashCode => this.body.hashCode;
}
