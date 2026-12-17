// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i9;

import 'package:dio/dio.dart' as _i12;
import 'package:tonik_util/tonik_util.dart' as _i10;
import 'package:wenyan_api/src/model/account_update.dart' as _i16;
import 'package:wenyan_api/src/operation/delete_account.dart' as _i4;
import 'package:wenyan_api/src/operation/get_account.dart' as _i3;
import 'package:wenyan_api/src/operation/get_config.dart' as _i7;
import 'package:wenyan_api/src/operation/get_quota.dart' as _i8;
import 'package:wenyan_api/src/operation/get_quota_entries.dart' as _i6;
import 'package:wenyan_api/src/operation/sign_out.dart' as _i2;
import 'package:wenyan_api/src/operation/update_account.dart' as _i5;
import 'package:wenyan_api/src/response_wrapper/delete_account_response.dart'
    as _i14;
import 'package:wenyan_api/src/response_wrapper/get_account_response.dart'
    as _i13;
import 'package:wenyan_api/src/response_wrapper/get_config_response.dart'
    as _i18;
import 'package:wenyan_api/src/response_wrapper/get_quota_entries_response.dart'
    as _i17;
import 'package:wenyan_api/src/response_wrapper/get_quota_response.dart'
    as _i19;
import 'package:wenyan_api/src/response_wrapper/sign_out_response.dart' as _i11;
import 'package:wenyan_api/src/response_wrapper/update_account_response.dart'
    as _i15;
import 'package:wenyan_api/src/server/server.dart' as _i1;

/// 当前登录的账号、这次登录、运行配置和额度。
class AccountApi {
  AccountApi(_i1.Server server)
    : _signOut = _i2.SignOut(server.baseUrl, () => server.dio),
      _getAccount = _i3.GetAccount(server.baseUrl, () => server.dio),
      _deleteAccount = _i4.DeleteAccount(server.baseUrl, () => server.dio),
      _updateAccount = _i5.UpdateAccount(server.baseUrl, () => server.dio),
      _getQuotaEntries = _i6.GetQuotaEntries(server.baseUrl, () => server.dio),
      _getConfig = _i7.GetConfig(server.baseUrl, () => server.dio),
      _getQuota = _i8.GetQuota(server.baseUrl, () => server.dio);

  final _i2.SignOut _signOut;

  final _i3.GetAccount _getAccount;

  final _i4.DeleteAccount _deleteAccount;

  final _i5.UpdateAccount _updateAccount;

  final _i6.GetQuotaEntries _getQuotaEntries;

  final _i7.GetConfig _getConfig;

  final _i8.GetQuota _getQuota;

  /// 退出登录
  /// 结束当前设备上的一次登录，这次登录签发的访问令牌立即失效，其他设备上的登录不受影响。
  /// `id` 不是合法的登录标识、不存在、或者属于别的账号，都返回 404。
  ///
  /// [id] 要结束的登录，取自令牌响应里的 `session_id`。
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
  _i9.Future<_i10.TonikResult<_i11.SignOutResponse, _i12.Response<_i9.Object?>>>
  signOut({
    required _i9.String id,
    _i10.TonikCancellation? cancellation,
  }) async => this._signOut(id: id, cancellation: cancellation);

  /// 当前登录的账号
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
  _i9.Future<
    _i10.TonikResult<_i13.GetAccountResponse, _i12.Response<_i9.Object?>>
  >
  getAccount({_i10.TonikCancellation? cancellation}) async =>
      this._getAccount(cancellation: cancellation);

  /// 注销账号并删除数据
  /// 注销是不可恢复的。立即生效：角色、图片、对话内容全部删除；这次登录之外的所有登录
  /// 也全部结束；已签发的访问令牌随即失效。通话流水脱敏保留，之后关联不到注销的账号。
  /// 邮箱被替换为不可逆的占位地址；同一邮箱之后重新注册得到的是全新账号（额度为 0）。
  /// 已注销的账号携带任何令牌访问都返回 401。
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
  _i9.Future<
    _i10.TonikResult<_i14.DeleteAccountResponse, _i12.Response<_i9.Object?>>
  >
  deleteAccount({_i10.TonikCancellation? cancellation}) async =>
      this._deleteAccount(cancellation: cancellation);

  /// 修改账号资料
  /// 目前只有昵称。昵称去掉首尾空白后保存；`null` 或空字符串表示清除昵称；
  /// 去掉首尾空白后最多 40 个字符，超长返回 400。响应是更新后的账号资料。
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
  _i9.Future<
    _i10.TonikResult<_i15.UpdateAccountResponse, _i12.Response<_i9.Object?>>
  >
  updateAccount({
    required _i16.AccountUpdate body,
    _i10.TonikCancellation? cancellation,
  }) async => this._updateAccount(body: body, cancellation: cancellation);

  /// 额度变动明细
  /// 按时间倒序返回这个账号的额度变动流水（发放、冻结、结算、退回、调整），
  /// 每条带变动后的余额。分页用游标：首页不带 `before`；响应里 `next_cursor` 不是
  /// `null` 时，把它作为 `before` 再请求一次拿更早的条目，直到 `next_cursor` 为 `null`。
  /// `limit` 上限 100，超出按 100 处理。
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
  _i9.Future<
    _i10.TonikResult<_i17.GetQuotaEntriesResponse, _i12.Response<_i9.Object?>>
  >
  getQuotaEntries({
    _i9.int limit = _i6.GetQuotaEntries.limitDefault,
    _i9.String? before,
    _i10.TonikCancellation? cancellation,
  }) async => this._getQuotaEntries(
    limit: limit,
    before: before,
    cancellation: cancellation,
  );

  /// 运行配置
  /// App 据此决定入口的显示与隐藏、升级提示和通话规则。服务端可以随时调整，客户端不写死这些值。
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
  _i9.Future<
    _i10.TonikResult<_i18.GetConfigResponse, _i12.Response<_i9.Object?>>
  >
  getConfig({_i10.TonikCancellation? cancellation}) async =>
      this._getConfig(cancellation: cancellation);

  /// 通话额度
  /// 以秒计。新账号的额度为 0，由运营方发放。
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
  _i9.Future<
    _i10.TonikResult<_i19.GetQuotaResponse, _i12.Response<_i9.Object?>>
  >
  getQuota({_i10.TonikCancellation? cancellation}) async =>
      this._getQuota(cancellation: cancellation);
}
