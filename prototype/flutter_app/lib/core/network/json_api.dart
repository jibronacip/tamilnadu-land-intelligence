abstract interface class JsonApi {
  Future<Object?> getJson(String path);

  Future<Object?> postJson(String path, {required Object body});

  Future<Object?> patchJson(String path, {required Object body});

  Future<Object?> deleteJson(String path);
}
