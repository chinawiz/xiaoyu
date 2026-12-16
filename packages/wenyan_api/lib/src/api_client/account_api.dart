// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i6;

import 'package:dio/dio.dart' as _i9;
import 'package:tonik_util/tonik_util.dart' as _i7;
import 'package:wenyan_api/src/operation/get_account.dart' as _i3;
import 'package:wenyan_api/src/operation/get_config.dart' as _i4;
import 'package:wenyan_api/src/operation/get_quota.dart' as _i5;
import 'package:wenyan_api/src/operation/sign_out.dart' as _i2;
import 'package:wenyan_api/src/response_wrapper/get_account_response.dart'
    as _i10;
import 'package:wenyan_api/src/response_wrapper/get_config_response.dart'
    as _i11;
import 'package:wenyan_api/src/response_wrapper/get_quota_response.dart'
    as _i12;
import 'package:wenyan_api/src/response_wrapper/sign_out_response.dart' as _i8;
import 'package:wenyan_api/src/server/server.dart' as _i1;

/// 当前登录的账号、这次登录、运行配置和额度。
class AccountApi {
  AccountApi(_i1.Server server)
    : _signOut = _i2.SignOut(server.baseUrl, () => server.dio),
      _getAccount = _i3.GetAccount(server.baseUrl, () => server.dio),
      _getConfig = _i4.GetConfig(server.baseUrl, () => server.dio),
      _getQuota = _i5.GetQuota(server.baseUrl, () => server.dio);

  final _i2.SignOut _signOut;

  final _i3.GetAccount _getAccount;

  final _i4.GetConfig _getConfig;

  final _i5.GetQuota _getQuota;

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
  _i6.Future<_i7.TonikResult<_i8.SignOutResponse, _i9.Response<_i6.Object?>>>
  signOut({
    required _i6.String id,
    _i7.TonikCancellation? cancellation,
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
  _i6.Future<
    _i7.TonikResult<_i10.GetAccountResponse, _i9.Response<_i6.Object?>>
  >
  getAccount({_i7.TonikCancellation? cancellation}) async =>
      this._getAccount(cancellation: cancellation);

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
  _i6.Future<_i7.TonikResult<_i11.GetConfigResponse, _i9.Response<_i6.Object?>>>
  getConfig({_i7.TonikCancellation? cancellation}) async =>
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
  _i6.Future<_i7.TonikResult<_i12.GetQuotaResponse, _i9.Response<_i6.Object?>>>
  getQuota({_i7.TonikCancellation? cancellation}) async =>
      this._getQuota(cancellation: cancellation);
}
