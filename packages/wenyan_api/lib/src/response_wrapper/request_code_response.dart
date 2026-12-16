// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:collection/collection.dart' as _i4;
import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/empty.dart' as _i2;
import 'package:wenyan_api/src/model/error.dart' as _i5;

sealed class RequestCodeResponse {
  const RequestCodeResponse();
}

@_i1.immutable
class RequestCodeResponse202 extends RequestCodeResponse {
  const RequestCodeResponse202({required this.body});

  final _i2.Empty body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    const _$deepEquals = _i4.DeepCollectionEquality();
    return other is RequestCodeResponse202 &&
        _$deepEquals.equals(other.body, this.body);
  }

  @_i3.override
  _i3.int get hashCode {
    const deepEquals = _i4.DeepCollectionEquality();
    return deepEquals.hash(this.body);
  }
}

@_i1.immutable
class RequestCodeResponse400 extends RequestCodeResponse {
  const RequestCodeResponse400({required this.body});

  final _i5.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RequestCodeResponse400 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RequestCodeResponse415 extends RequestCodeResponse {
  const RequestCodeResponse415({required this.body});

  final _i5.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RequestCodeResponse415 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class RequestCodeResponse500 extends RequestCodeResponse {
  const RequestCodeResponse500({required this.body});

  final _i5.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is RequestCodeResponse500 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
