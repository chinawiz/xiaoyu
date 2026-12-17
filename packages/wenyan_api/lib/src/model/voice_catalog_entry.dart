// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:convert' as _i5;
import 'dart:core' as _i3;

import 'package:meta/meta.dart' as _i2;
import 'package:tonik_util/tonik_util.dart' as _i1;
import 'package:wenyan_api/src/model/voice_catalog_entry_provider_model.dart'
    as _i4;

@_i2.immutable
class VoiceCatalogEntry extends _i1.ObjectParameterEncodable
    implements _i1.UriEncodable {
  const VoiceCatalogEntry({
    required this.provider,
    required this.voiceId,
    required this.name,
    required this.description,
    required this.languages,
    required this.languageSummary,
    required this.trialUrl,
  });

  factory VoiceCatalogEntry.fromSimple(
    _i3.String? value, {
    required _i3.bool explode,
    _i3.bool isHeader = false,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: ',',
      expectedKeys: {
        r'provider',
        r'voice_id',
        r'name',
        r'description',
        r'languages',
        r'language_summary',
        r'trial_url',
      },
      listKeys: {},
      context: r'VoiceCatalogEntry',
      isHeader: isHeader,
      percentDecodeKeys: false,
    );
    return VoiceCatalogEntry(
      provider: _i4.VoiceCatalogEntryProviderModel.fromSimple(
        _$values[r'provider'],
        explode: explode,
      ),
      voiceId: _$values[r'voice_id'].decodeSimpleString(
        context: r'VoiceCatalogEntry.voice_id',
      ),
      name: _$values[r'name'].decodeSimpleString(
        context: r'VoiceCatalogEntry.name',
      ),
      description: _$values[r'description'].decodeSimpleString(
        context: r'VoiceCatalogEntry.description',
      ),
      languages: _$values[r'languages'].decodeSimpleString(
        context: r'VoiceCatalogEntry.languages',
      ),
      languageSummary: _$values[r'language_summary'].decodeSimpleString(
        context: r'VoiceCatalogEntry.language_summary',
      ),
      trialUrl: _$values[r'trial_url'].decodeSimpleString(
        context: r'VoiceCatalogEntry.trial_url',
      ),
    );
  }

  factory VoiceCatalogEntry.fromJson(_i3.Object? json) {
    final _$map = json.decodeMap(context: r'VoiceCatalogEntry');
    return VoiceCatalogEntry(
      provider: _i4.VoiceCatalogEntryProviderModel.fromJson(_$map[r'provider']),
      voiceId: _$map[r'voice_id'].decodeJsonString(
        context: r'VoiceCatalogEntry.voice_id',
      ),
      name: _$map[r'name'].decodeJsonString(context: r'VoiceCatalogEntry.name'),
      description: _$map[r'description'].decodeJsonString(
        context: r'VoiceCatalogEntry.description',
      ),
      languages: _$map[r'languages'].decodeJsonString(
        context: r'VoiceCatalogEntry.languages',
      ),
      languageSummary: _$map[r'language_summary'].decodeJsonString(
        context: r'VoiceCatalogEntry.language_summary',
      ),
      trialUrl: _$map[r'trial_url'].decodeJsonString(
        context: r'VoiceCatalogEntry.trial_url',
      ),
    );
  }

  factory VoiceCatalogEntry.fromForm(
    _i3.String? value, {
    required _i3.bool explode,
  }) {
    final _$values = value.decodeObject(
      explode: explode,
      explodeSeparator: '&',
      expectedKeys: {
        r'provider',
        r'voice_id',
        r'name',
        r'description',
        r'languages',
        r'language_summary',
        r'trial_url',
      },
      listKeys: {},
      context: r'VoiceCatalogEntry',
    );
    return VoiceCatalogEntry(
      provider: _i4.VoiceCatalogEntryProviderModel.fromForm(
        _$values[r'provider'],
        explode: explode,
      ),
      voiceId: _$values[r'voice_id'].decodeFormString(
        context: r'VoiceCatalogEntry.voice_id',
      ),
      name: _$values[r'name'].decodeFormString(
        context: r'VoiceCatalogEntry.name',
      ),
      description: _$values[r'description'].decodeFormString(
        context: r'VoiceCatalogEntry.description',
      ),
      languages: _$values[r'languages'].decodeFormString(
        context: r'VoiceCatalogEntry.languages',
      ),
      languageSummary: _$values[r'language_summary'].decodeFormString(
        context: r'VoiceCatalogEntry.language_summary',
      ),
      trialUrl: _$values[r'trial_url'].decodeFormString(
        context: r'VoiceCatalogEntry.trial_url',
      ),
    );
  }

  final _i4.VoiceCatalogEntryProviderModel provider;

  /// 该供应商下的音色标识，与 `provider` 组成兼容组合。
  final _i3.String voiceId;

  final _i3.String name;

  final _i3.String description;

  /// 支持的语言，完整列表。
  final _i3.String languages;

  /// 支持语言的摘要，用于列表展示。
  final _i3.String languageSummary;

  /// 试听素材地址；没有素材的音色为空字符串，不显示试听按钮。
  final _i3.String trialUrl;

  @_i3.override
  _i3.Object? toJson() => {
    r'provider': this.provider.toJson(),
    r'voice_id': this.voiceId,
    r'name': this.name,
    r'description': this.description,
    r'languages': this.languages,
    r'language_summary': this.languageSummary,
    r'trial_url': this.trialUrl,
  };

  VoiceCatalogEntry Function({
    _i4.VoiceCatalogEntryProviderModel? provider,
    _i3.String? voiceId,
    _i3.String? name,
    _i3.String? description,
    _i3.String? languages,
    _i3.String? languageSummary,
    _i3.String? trialUrl,
  })
  get copyWith {
    return ({
      _i4.VoiceCatalogEntryProviderModel? provider,
      _i3.String? voiceId,
      _i3.String? name,
      _i3.String? description,
      _i3.String? languages,
      _i3.String? languageSummary,
      _i3.String? trialUrl,
    }) => VoiceCatalogEntry(
      provider: provider ?? this.provider,
      voiceId: voiceId ?? this.voiceId,
      name: name ?? this.name,
      description: description ?? this.description,
      languages: languages ?? this.languages,
      languageSummary: languageSummary ?? this.languageSummary,
      trialUrl: trialUrl ?? this.trialUrl,
    );
  }

  @_i3.override
  _i3.bool operator ==(_i3.Object other) {
    if (_i3.identical(this, other)) return true;
    return other is VoiceCatalogEntry &&
        other.provider == this.provider &&
        other.voiceId == this.voiceId &&
        other.name == this.name &&
        other.description == this.description &&
        other.languages == this.languages &&
        other.languageSummary == this.languageSummary &&
        other.trialUrl == this.trialUrl;
  }

  @_i3.override
  _i3.int get hashCode {
    return _i3.Object.hashAll([
      this.provider,
      this.voiceId,
      this.name,
      this.description,
      this.languages,
      this.languageSummary,
      this.trialUrl,
    ]);
  }

  _i1.EncodingShape get currentEncodingShape => _i1.EncodingShape.complex;

  @_i3.override
  _i3.Map<_i3.String, _i1.PropertyValue> parameterProperties({
    _i3.bool allowEmpty = true,
  }) {
    final _$result = <_i3.String, _i1.PropertyValue>{};
    _$result[r'provider'] = _i1.PropertyValue.scalar(this.provider.toJson());
    _$result[r'voice_id'] = _i1.PropertyValue.scalar(this.voiceId);
    _$result[r'name'] = _i1.PropertyValue.scalar(this.name);
    _$result[r'description'] = _i1.PropertyValue.scalar(this.description);
    _$result[r'languages'] = _i1.PropertyValue.scalar(this.languages);
    _$result[r'language_summary'] = _i1.PropertyValue.scalar(
      this.languageSummary,
    );
    _$result[r'trial_url'] = _i1.PropertyValue.scalar(this.trialUrl);
    return _$result;
  }

  @_i3.override
  _i3.String uriEncode({
    required _i3.bool allowEmpty,
    required _i5.Encoding textEncoding,
    _i3.bool useQueryComponent = false,
    _i3.bool allowReserved = false,
  }) {
    throw _i1.EncodingException(
      r'Cannot uriEncode VoiceCatalogEntry: complex types cannot be URI-encoded',
    );
  }
}
