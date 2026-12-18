// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i12;

import 'package:dio/dio.dart' as _i15;
import 'package:tonik_util/tonik_util.dart' as _i13;
import 'package:wenyan_api/src/model/avatar_create.dart' as _i25;
import 'package:wenyan_api/src/model/character_edit.dart' as _i21;
import 'package:wenyan_api/src/model/character_write.dart' as _i17;
import 'package:wenyan_api/src/operation/create_avatar.dart' as _i8;
import 'package:wenyan_api/src/operation/create_character.dart' as _i3;
import 'package:wenyan_api/src/operation/delete_character.dart' as _i5;
import 'package:wenyan_api/src/operation/edit_character.dart' as _i6;
import 'package:wenyan_api/src/operation/get_avatar_status.dart' as _i9;
import 'package:wenyan_api/src/operation/get_character.dart' as _i4;
import 'package:wenyan_api/src/operation/list_characters.dart' as _i2;
import 'package:wenyan_api/src/operation/list_official_characters.dart' as _i10;
import 'package:wenyan_api/src/operation/list_voices.dart' as _i11;
import 'package:wenyan_api/src/operation/upload_image.dart' as _i7;
import 'package:wenyan_api/src/request_body/v1_images_post_body_request_body.dart'
    as _i23;
import 'package:wenyan_api/src/response_wrapper/create_avatar_response.dart'
    as _i24;
import 'package:wenyan_api/src/response_wrapper/create_character_response.dart'
    as _i16;
import 'package:wenyan_api/src/response_wrapper/delete_character_response.dart'
    as _i19;
import 'package:wenyan_api/src/response_wrapper/edit_character_response.dart'
    as _i20;
import 'package:wenyan_api/src/response_wrapper/get_avatar_status_response.dart'
    as _i26;
import 'package:wenyan_api/src/response_wrapper/get_character_response.dart'
    as _i18;
import 'package:wenyan_api/src/response_wrapper/list_characters_response.dart'
    as _i14;
import 'package:wenyan_api/src/response_wrapper/list_official_characters_response.dart'
    as _i27;
import 'package:wenyan_api/src/response_wrapper/list_voices_response.dart'
    as _i28;
import 'package:wenyan_api/src/response_wrapper/upload_image_response.dart'
    as _i22;
import 'package:wenyan_api/src/server/server.dart' as _i1;

/// 角色与形象。完整角色配置以服务端为准，客户端缓存展示。
class CharacterApi {
  CharacterApi(_i1.Server server)
    : _listCharacters = _i2.ListCharacters(server.baseUrl, () => server.dio),
      _createCharacter = _i3.CreateCharacter(server.baseUrl, () => server.dio),
      _getCharacter = _i4.GetCharacter(server.baseUrl, () => server.dio),
      _deleteCharacter = _i5.DeleteCharacter(server.baseUrl, () => server.dio),
      _editCharacter = _i6.EditCharacter(server.baseUrl, () => server.dio),
      _uploadImage = _i7.UploadImage(server.baseUrl, () => server.dio),
      _createAvatar = _i8.CreateAvatar(server.baseUrl, () => server.dio),
      _getAvatarStatus = _i9.GetAvatarStatus(server.baseUrl, () => server.dio),
      _listOfficialCharacters = _i10.ListOfficialCharacters(
        server.baseUrl,
        () => server.dio,
      ),
      _listVoices = _i11.ListVoices(server.baseUrl, () => server.dio);

  final _i2.ListCharacters _listCharacters;

  final _i3.CreateCharacter _createCharacter;

  final _i4.GetCharacter _getCharacter;

  final _i5.DeleteCharacter _deleteCharacter;

  final _i6.EditCharacter _editCharacter;

  final _i7.UploadImage _uploadImage;

  final _i8.CreateAvatar _createAvatar;

  final _i9.GetAvatarStatus _getAvatarStatus;

  final _i10.ListOfficialCharacters _listOfficialCharacters;

  final _i11.ListVoices _listVoices;

  /// 角色列表
  /// 这个账号的全部角色，按创建时间从早到晚。已删除的角色不在列表里；
  /// 其他账号的角色看不到。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i14.ListCharactersResponse, _i15.Response<_i12.Object?>>
  >
  listCharacters({_i13.TonikCancellation? cancellation}) async =>
      this._listCharacters(cancellation: cancellation);

  /// 新建角色
  /// 三种来源，选其一：
  ///
  /// - 自建：必须带 `name`、`prompt`、`voice`，且带 `avatar_id`（自己创建的形象资产）
  ///   或 `official_character_id`（官方推荐形象）之一，两者不能同时出现；
  /// - 复制：带 `source_character_id`，内容取自来源角色（新 id，不继承对话内容），
  ///   正文里的文本字段可以覆盖来源值，但不能再带 `avatar_id` 或 `official_character_id`。
  ///
  /// 名称去掉首尾空白后 1～30 字符；提示词 1～50000 字符，不截断，原文保存；
  /// 开场提示最长 200 字符；超限返回 400。
  /// 名称、简介与人设（`prompt`）在保存时过敏感词表（词表由运营方维护，后台可配置），
  /// 命中返回 400 `sensitiveWord`，本次保存不生效（PLAN §3.5）。
  /// 每个账号同时最多 `GET /v1/config` 下发的 `max_characters` 个角色，超出返回 400
  /// `tooManyCharacters`。`avatar_id` 必须是本账号的形象资产，否则 400。
  ///
  ///
  /// Response 400 (application/json):
  /// **Example** "invalidRequest":
  /// ```json
  /// {
  ///   "error": "invalidRequest"
  /// }
  /// ```
  ///
  /// **Example** "tooManyCharacters":
  /// ```json
  /// {
  ///   "error": "tooManyCharacters"
  /// }
  /// ```
  ///
  /// **Example** "sensitiveWord":
  /// ```json
  /// {
  ///   "error": "sensitiveWord"
  /// }
  /// ```
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 415 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unsupportedMediaType"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i16.CreateCharacterResponse, _i15.Response<_i12.Object?>>
  >
  createCharacter({
    required _i17.CharacterWrite body,
    _i13.TonikCancellation? cancellation,
  }) async => this._createCharacter(body: body, cancellation: cancellation);

  /// 角色详情
  /// 不存在、不属于本账号、或已删除的角色一律 404。
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i18.GetCharacterResponse, _i15.Response<_i12.Object?>>
  >
  getCharacter({
    required _i12.String id,
    _i13.TonikCancellation? cancellation,
  }) async => this._getCharacter(id: id, cancellation: cancellation);

  /// 删除角色
  /// 删除在服务端生效并同步到所有设备。软删除：角色 id 不复用，历史仍能指向它；
  /// 与其他角色共享的图片和形象资产不会被级联删除（CHAR-07）。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i19.DeleteCharacterResponse, _i15.Response<_i12.Object?>>
  >
  deleteCharacter({
    required _i12.String id,
    _i13.TonikCancellation? cancellation,
  }) async => this._deleteCharacter(id: id, cancellation: cancellation);

  /// 编辑角色
  /// 稀疏更新：正文字段缺哪个就保留哪个，`voice` 整组一起换。校验规则与新建相同
  /// （名称 1～30、提示词 1～50000、开场提示 ≤200、`avatar_id` 必须属于本账号）。
  /// 名称、简介与人设同样过敏感词表，命中返回 400 `sensitiveWord`，本次编辑不生效。
  /// 保存后下一场通话生效（PRD §13.3）。每次成功的编辑把 `revision` 加一，
  /// 客户端缓存据此判断先后。空请求体也算一次保存。
  ///
  ///
  /// Response 400 (application/json):
  /// **Example** "invalidRequest":
  /// ```json
  /// {
  ///   "error": "invalidRequest"
  /// }
  /// ```
  ///
  /// **Example** "sensitiveWord":
  /// ```json
  /// {
  ///   "error": "sensitiveWord"
  /// }
  /// ```
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 415 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unsupportedMediaType"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i20.EditCharacterResponse, _i15.Response<_i12.Object?>>
  >
  editCharacter({
    required _i21.CharacterEdit body,
    required _i12.String id,
    _i13.TonikCancellation? cancellation,
  }) async =>
      this._editCharacter(body: body, id: id, cancellation: cancellation);

  /// 上传原图
  /// 请求体是图片文件的原始字节，`Content-Type` 必须是 `image/png`、`image/jpeg` 或
  /// `image/webp`，且与文件头的实际格式一致（服务端按文件头复核，不看文件名）。
  /// 大小上限 20 MB，超出返回 413；格式不符返回 400。
  /// 服务端先剥离 EXIF 等元数据再存储，避免拍摄地点和设备信息上服务器（DESIGN §6.3）。
  /// 原图保留用于形象 90 天到期后的重建（CHAR-08）。响应里的 `byte_size` 是剥离后
  /// 实际存储的字节数。
  ///
  ///
  /// Response 400 (application/json):
  /// **Example** "emailInvalid":
  /// ```json
  /// {
  ///   "error": "emailInvalid"
  /// }
  /// ```
  ///
  /// **Example** "invalidRequest":
  /// ```json
  /// {
  ///   "error": "invalidRequest"
  /// }
  /// ```
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 413 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "imageTooLarge"
  /// }
  /// ```
  ///
  /// Response 415 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unsupportedMediaType"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i22.UploadImageResponse, _i15.Response<_i12.Object?>>
  >
  uploadImage({
    required _i23.V1ImagesPostBodyRequestBody body,
    _i13.TonikCancellation? cancellation,
  }) async => this._uploadImage(body: body, cancellation: cancellation);

  /// 创建形象资产
  /// 用一张本账号已上传的原图向平台发起形象创建（CHAR-10）。平台凭证由服务端持有，
  /// 请求里没有、也不需要任何平台凭证。`image_id` 必须是本账号的原图，否则 400。
  /// 同一张图的重复提交回答同一个资产（重试不会建出第二个）；已失败的资产不算，
  /// 可以重新创建。响应里的 `status` 不是就绪：就绪与否以
  /// `GET /v1/avatars/{id}` 的查询为准（CHAR-03）。平台不可用时返回 503，
  /// 客户端提示稍后重试，不排队。
  ///
  ///
  /// Response 400 (application/json):
  /// **Example** "emailInvalid":
  /// ```json
  /// {
  ///   "error": "emailInvalid"
  /// }
  /// ```
  ///
  /// **Example** "invalidRequest":
  /// ```json
  /// {
  ///   "error": "invalidRequest"
  /// }
  /// ```
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 415 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unsupportedMediaType"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  ///
  /// Response 503 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "platformUnavailable"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i24.CreateAvatarResponse, _i15.Response<_i12.Object?>>
  >
  createAvatar({
    required _i25.AvatarCreate body,
    _i13.TonikCancellation? cancellation,
  }) async => this._createAvatar(body: body, cancellation: cancellation);

  /// 查询形象处理状态
  /// 还在处理中的资产每次查询都向平台问一遍最新状态并记录；已成功的和已失败的不再
  /// 问平台。失败时 `failure_reason` 带平台给的原因。不存在或不属于本账号的资产 404。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 404 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "notFound"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  ///
  /// Response 503 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "platformUnavailable"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i26.GetAvatarStatusResponse, _i15.Response<_i12.Object?>>
  >
  getAvatarStatus({
    required _i12.String id,
    _i13.TonikCancellation? cancellation,
  }) async => this._getAvatarStatus(id: id, cancellation: cancellation);

  /// 官方推荐形象目录
  /// 服务端统一预建、所有账号共用的官方推荐形象（CHAR-09），带目录版本号。
  /// 形象的预建依赖平台接入；平台接通前这个目录是空的，`items` 为 `[]`。
  /// 选用一个条目即以它为来源新建角色（`POST /v1/characters` 的
  /// `official_character_id`）。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<
      _i27.ListOfficialCharactersResponse,
      _i15.Response<_i12.Object?>
    >
  >
  listOfficialCharacters({_i13.TonikCancellation? cancellation}) async =>
      this._listOfficialCharacters(cancellation: cancellation);

  /// 音色目录
  /// 服务端下发的实时音色目录（VOICE-01），带目录版本号。只有兼容组合
  /// （供应商与音色 id）会出现；试听音频仍随 App 打包，有素材的音色
  /// `trial_url` 之外另有本地路径可用。
  ///
  ///
  /// Response 401 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "unauthorized"
  /// }
  /// ```
  ///
  /// Response 500 (application/json):
  /// **Example**:
  /// ```json
  /// {
  ///   "error": "internal"
  /// }
  /// ```
  _i12.Future<
    _i13.TonikResult<_i28.ListVoicesResponse, _i15.Response<_i12.Object?>>
  >
  listVoices({_i13.TonikCancellation? cancellation}) async =>
      this._listVoices(cancellation: cancellation);
}
