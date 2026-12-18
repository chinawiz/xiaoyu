// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/call_detail.dart' as _i2;
import 'package:wenyan_api/src/model/error.dart' as _i4;

sealed class EndCallResponse {
  const EndCallResponse();
}

@_i1.immutable
class EndCallResponse200 extends EndCallResponse {
  const EndCallResponse200({required this.body});

  final _i2.CallDetail body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is EndCallResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class EndCallResponse401 extends EndCallResponse {
  const EndCallResponse401({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is EndCallResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class EndCallResponse404 extends EndCallResponse {
  const EndCallResponse404({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is EndCallResponse404 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class EndCallResponse500 extends EndCallResponse {
  const EndCallResponse500({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is EndCallResponse500 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
