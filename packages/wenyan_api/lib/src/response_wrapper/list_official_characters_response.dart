// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i1;
import 'package:wenyan_api/src/model/error.dart' as _i4;
import 'package:wenyan_api/src/model/official_character_catalog.dart' as _i2;

sealed class ListOfficialCharactersResponse {
  const ListOfficialCharactersResponse();
}

@_i1.immutable
class ListOfficialCharactersResponse200 extends ListOfficialCharactersResponse {
  const ListOfficialCharactersResponse200({required this.body});

  final _i2.OfficialCharacterCatalog body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListOfficialCharactersResponse200 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class ListOfficialCharactersResponse401 extends ListOfficialCharactersResponse {
  const ListOfficialCharactersResponse401({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListOfficialCharactersResponse401 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}

@_i1.immutable
class ListOfficialCharactersResponse500 extends ListOfficialCharactersResponse {
  const ListOfficialCharactersResponse500({required this.body});

  final _i4.Error body;

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is ListOfficialCharactersResponse500 &&
        other.body == this.body;
  }

  @_i3.override
  _i3.int get hashCode => this.body.hashCode;
}
