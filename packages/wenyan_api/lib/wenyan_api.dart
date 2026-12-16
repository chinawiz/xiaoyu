// Generated code - do not modify by hand
// ignore_for_file: lines_longer_than_80_chars


/// 温言托管服务 API
/// Version 0.1.0
/// 面向 App 的公共接口，前缀 `/v1`，请求与响应都是 JSON。
/// 
/// - 除“登录”分组下的三个接口外，都需要访问令牌。
/// - 出错时状态码表明类别，响应体里的 `error` 是稳定的错误码。
/// - 本文件与实现同步维护，目前靠人工对照测试，自动校验尚未做。没有列出的路径和方法不在契约内，它们的响应格式不保证。
/// 


library;

export 'src/api_client/account_api.dart';
export 'src/api_client/auth_api.dart';
export 'src/model/account.dart';
export 'src/model/announcement.dart';
export 'src/model/app_config.dart';
export 'src/model/app_config_announcement_all_of_model.dart';
export 'src/model/app_config_app_model.dart';
export 'src/model/app_config_calls_model.dart';
export 'src/model/app_config_features_model.dart';
export 'src/model/code_request.dart';
export 'src/model/empty.dart';
export 'src/model/error.dart';
export 'src/model/error_error_model.dart';
export 'src/model/quota.dart';
export 'src/model/refresh_request.dart';
export 'src/model/token_request.dart';
export 'src/model/tokens.dart';
export 'src/response_wrapper/exchange_code_response.dart';
export 'src/response_wrapper/get_account_response.dart';
export 'src/response_wrapper/get_config_response.dart';
export 'src/response_wrapper/get_quota_response.dart';
export 'src/response_wrapper/refresh_tokens_response.dart';
export 'src/response_wrapper/request_code_response.dart';
export 'src/response_wrapper/sign_out_response.dart';
export 'src/server/server.dart';
