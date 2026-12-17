// Generated code - do not modify by hand

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'dart:core' as _i3;
import 'dart:typed_data' as _i7;

import 'package:dio/dio.dart' as _i5;
import 'package:tonik_util/tonik_util.dart' as _i4;
import 'package:wenyan_api/src/model/error.dart' as _i9;
import 'package:wenyan_api/src/model/stored_image.dart' as _i8;
import 'package:wenyan_api/src/operation/dio_operation.dart' as _i1;
import 'package:wenyan_api/src/request_body/v1_images_post_body_request_body.dart'
    as _i6;
import 'package:wenyan_api/src/response_wrapper/upload_image_response.dart'
    as _i2;

final class UploadImage extends _i1.DioOperation<_i2.UploadImageResponse> {
  UploadImage(super.baseUrl, super.clientAccessor);

  _i3.Future<
    _i4.TonikResult<_i2.UploadImageResponse, _i5.Response<_i3.Object?>>
  >
  call({
    required _i6.V1ImagesPostBodyRequestBody body,
    _i4.TonikCancellation? cancellation,
  }) {
    return this.execute(
      cancellation: cancellation,
      prepare: () => _i1.DioOperationRequest(
        path: _path(),
        query: null,
        data: _data(body: body),
        options: _options(body: body),
      ),
      decode: _parseResponse,
    );
  }

  _i3.List<_i3.String> _path() {
    return [r'v1', r'images'];
  }

  _i3.Object? _data({required _i6.V1ImagesPostBodyRequestBody body}) {
    return switch (body) {
      final _i6.V1ImagesPostBodyRequestBodyPng value => _i7.Uint8List.fromList(
        value.value.toBytes(),
      ),
      final _i6.V1ImagesPostBodyRequestBodyJpeg value => _i7.Uint8List.fromList(
        value.value.toBytes(),
      ),
      final _i6.V1ImagesPostBodyRequestBodyWebp value => _i7.Uint8List.fromList(
        value.value.toBytes(),
      ),
    };
  }

  _i5.Options _options({required _i6.V1ImagesPostBodyRequestBody body}) {
    final _$contentType = switch (body) {
      _i6.V1ImagesPostBodyRequestBodyPng _ => r'image/png',

      _i6.V1ImagesPostBodyRequestBodyJpeg _ => r'image/jpeg',

      _i6.V1ImagesPostBodyRequestBodyWebp _ => r'image/webp',
    };
    final _$headers = <_i3.String, _i3.dynamic>{};
    _$headers['Accept'] = r'application/json';
    return _i5.Options(
      method: 'POST',
      headers: _$headers,
      contentType: _$contentType,
      responseType: _i5.ResponseType.bytes,
      validateStatus: (_) => true,
    );
  }

  _i2.UploadImageResponse _parseResponse(
    _i5.Response<_i3.List<_i3.int>> response,
  ) {
    final _$mediaType = _i4.extractMediaType(
      response.headers.value('content-type'),
    );
    switch ((response.statusCode, _$mediaType)) {
      case (200, r'application/json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.data);
        final _$body = _i8.StoredImage.fromJson(_$json);
        return _i2.UploadImageResponse200(body: _$body);
      case (200, _):
        final _$content =
            response.headers.value('content-type') ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (400, r'application/json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.data);
        final _$body = _i9.Error.fromJson(_$json);
        return _i2.UploadImageResponse400(body: _$body);
      case (400, _):
        final _$content =
            response.headers.value('content-type') ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (401, r'application/json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.data);
        final _$body = _i9.Error.fromJson(_$json);
        return _i2.UploadImageResponse401(body: _$body);
      case (401, _):
        final _$content =
            response.headers.value('content-type') ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (413, r'application/json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.data);
        final _$body = _i9.Error.fromJson(_$json);
        return _i2.UploadImageResponse413(body: _$body);
      case (413, _):
        final _$content =
            response.headers.value('content-type') ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (415, r'application/json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.data);
        final _$body = _i9.Error.fromJson(_$json);
        return _i2.UploadImageResponse415(body: _$body);
      case (415, _):
        final _$content =
            response.headers.value('content-type') ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
      case (500, r'application/json'):
        final _$json = _i4.decodeResponseJson<_i3.Object?>(response.data);
        final _$body = _i9.Error.fromJson(_$json);
        return _i2.UploadImageResponse500(body: _$body);
      default:
        final _$content =
            response.headers.value('content-type') ?? 'not specified';
        final _$matched = _$mediaType ?? 'none';
        final _$status = response.statusCode;
        throw _i4.ResponseDecodingException(
          'Unexpected content type: ${_$content} (matched as: ${_$matched}) for status code: ${_$status}',
        );
    }
  }
}
