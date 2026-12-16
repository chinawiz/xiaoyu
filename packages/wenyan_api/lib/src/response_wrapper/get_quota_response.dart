// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/error.dart' as _i4;
import 'package:wenyan_api/src/model/quota.dart' as _i2;

sealed class GetQuotaResponse {
  const GetQuotaResponse();
}

@_i1.immutable
class GetQuotaResponse200 extends GetQuotaResponse {
  const GetQuotaResponse200({required this.body});

  final _i2.Quota body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetQuotaResponse200 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetQuotaResponse401 extends GetQuotaResponse {
  const GetQuotaResponse401({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetQuotaResponse401 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class GetQuotaResponse500 extends GetQuotaResponse {
  const GetQuotaResponse500({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is GetQuotaResponse500 && other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
