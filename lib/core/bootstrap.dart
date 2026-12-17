import '../repositories/endpoint_repository.dart';

/// Makes each saved endpoint's `hasApiKey` say whether the key store really
/// holds its key: keys saved in the Keychain (before the key file) didn't come
/// along, and the file can be edited or deleted by hand.
Future<void> syncEndpointKeys(
  EndpointRepository endpoints,
  ApiKeyStore keys,
) async {
  for (final e in await endpoints.watchEndpoints().first) {
    final has = await keys.read(e.id) != null;
    if (has != e.hasApiKey) await endpoints.save(e.copyWith(hasApiKey: has));
  }
}
