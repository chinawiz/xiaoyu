// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i5;

import 'package:dio/dio.dart' as _i8;
import 'package:tonik_util/tonik_util.dart' as _i6;
import 'package:wenyan_api/src/model/code_request.dart' as _i9;
import 'package:wenyan_api/src/model/refresh_request.dart' as _i13;
import 'package:wenyan_api/src/model/token_request.dart' as _i11;
import 'package:wenyan_api/src/operation/exchange_code.dart' as _i3;
import 'package:wenyan_api/src/operation/refresh_tokens.dart' as _i4;
import 'package:wenyan_api/src/operation/request_code.dart' as _i2;
import 'package:wenyan_api/src/response_wrapper/exchange_code_response.dart'
    as _i10;
import 'package:wenyan_api/src/response_wrapper/refresh_tokens_response.dart'
    as _i12;
import 'package:wenyan_api/src/response_wrapper/request_code_response.dart'
    as _i7;
import 'package:wenyan_api/src/server/server.dart' as _i1;

/// 请求验证码、换取令牌、刷新令牌。不需要访问令牌。
class AuthApi {
  AuthApi(_i1.Server server)
    : _requestCode = _i2.RequestCode(server.baseUrl, () => server.dio),
      _exchangeCode = _i3.ExchangeCode(server.baseUrl, () => server.dio),
      _refreshTokens = _i4.RefreshTokens(server.baseUrl, () => server.dio);

  final _i2.RequestCode _requestCode;

  final _i3.ExchangeCode _exchangeCode;

  final _i4.RefreshTokens _refreshTokens;

  /// 请求验证码
  /// 邮箱格式正确就返回 202。只有受邀名单里的邮箱会真的收到验证码。
  ///
  /// 以下三种情况返回完全相同的 202，且不发信，所以无法从响应判断一个邮箱是否受邀：
  /// 邮箱不在受邀名单；距这个邮箱上一次收到验证码不足 60 秒；这个邮箱或这个网络地址
  /// 在最近一小时内收到的验证码已达上限（每邮箱 5 次，每网络地址 20 次）。
  /// 客户端自己显示 60 秒的重发倒计时，不要自动重试。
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
  _i5.Future<
    _i6.TonikResult<_i7.RequestCodeResponse, _i8.Response<_i5.Object?>>
  >
  requestCode({
    required _i9.CodeRequest body,
    _i6.TonikCancellation? cancellation,
  }) async => this._requestCode(body: body, cancellation: cancellation);

  /// 用验证码换取令牌
  /// 验证码正确即注册并登录：邮箱没有账号就创建，已有账号则直接登录。
  /// 验证码有效期 10 分钟，最多可尝试 5 次；每个验证码只能用一次；请求新验证码后，旧的立即作废。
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
  ///   "error": "codeRejected"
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
  _i5.Future<
    _i6.TonikResult<_i10.ExchangeCodeResponse, _i8.Response<_i5.Object?>>
  >
  exchangeCode({
    required _i11.TokenRequest body,
    _i6.TonikCancellation? cancellation,
  }) async => this._exchangeCode(body: body, cancellation: cancellation);

  /// 用刷新令牌换取新的令牌
  /// 每个刷新令牌只能用一次，用过后返回新的访问令牌和刷新令牌，`session_id` 不变。
  ///
  /// 把已经用过的刷新令牌再提交一次，服务端会结束这整次登录：之后无论是旧令牌还是
  /// 刚换到的新令牌都会被拒绝。两个请求同时提交同一个刷新令牌也是同样的结果，
  /// 所以客户端同一时刻只能有一个刷新请求在进行。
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
  ///   "error": "refreshRejected"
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
  _i5.Future<
    _i6.TonikResult<_i12.RefreshTokensResponse, _i8.Response<_i5.Object?>>
  >
  refreshTokens({
    required _i13.RefreshRequest body,
    _i6.TonikCancellation? cancellation,
  }) async => this._refreshTokens(body: body, cancellation: cancellation);
}
