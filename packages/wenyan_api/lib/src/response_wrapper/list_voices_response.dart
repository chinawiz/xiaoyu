// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/error.dart' as _i4;
import 'package:wenyan_api/src/model/voice_catalog.dart' as _i2;

sealed class ListVoicesResponse {
  const ListVoicesResponse();
}

@_i1.immutable
class ListVoicesResponse200 extends ListVoicesResponse {
  const ListVoicesResponse200({required this.body});

  final _i2.VoiceCatalog body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListVoicesResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class ListVoicesResponse401 extends ListVoicesResponse {
  const ListVoicesResponse401({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListVoicesResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class ListVoicesResponse500 extends ListVoicesResponse {
  const ListVoicesResponse500({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListVoicesResponse500 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
