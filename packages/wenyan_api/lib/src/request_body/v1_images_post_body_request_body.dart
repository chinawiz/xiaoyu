// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:tonik_util/tonik_util.dart' as _i2;

@_i1.immutable
sealed class V1ImagesPostBodyRequestBody {
  const V1ImagesPostBodyRequestBody();
}

@_i1.immutable
class V1ImagesPostBodyRequestBodyPng extends V1ImagesPostBodyRequestBody {
  const V1ImagesPostBodyRequestBodyPng(this.value);

  final _i2.TonikFile value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is V1ImagesPostBodyRequestBodyPng && other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}

@_i1.immutable
class V1ImagesPostBodyRequestBodyJpeg extends V1ImagesPostBodyRequestBody {
  const V1ImagesPostBodyRequestBodyJpeg(this.value);

  final _i2.TonikFile value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is V1ImagesPostBodyRequestBodyJpeg &&
        other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}

@_i1.immutable
class V1ImagesPostBodyRequestBodyWebp extends V1ImagesPostBodyRequestBody {
  const V1ImagesPostBodyRequestBodyWebp(this.value);

  final _i2.TonikFile value;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is V1ImagesPostBodyRequestBodyWebp &&
        other.value == this.value;
  }

  @_i3.override
  _i3.int get hashCode => this.value.hashCode;
}
