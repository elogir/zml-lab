import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/providers/undo_queue.dart';
import '../../../models/api_endpoint.dart';
import '../../../repositories/endpoint_repository.dart';

part 'endpoints_providers.g.dart';

/// Deletes [endpoint] and its API key; for a few seconds [undo]'s toast can
/// put both back.
Future<void> deleteEndpoint(
  ApiEndpoint endpoint, {
  required EndpointRepository endpoints,
  required ApiKeyStore keys,
  required UndoQueue undo,
}) async {
  // Kept in memory for the undo only: the key leaves the store right away.
  final key = endpoint.hasApiKey ? await keys.read(endpoint.id) : null;
  // The row first: a key that fails to go mustn't keep the endpoint around.
  await endpoints.delete(endpoint.id);
  await keys.delete(endpoint.id);
  undo.offer(
    'Deleted endpoint ${endpoint.name}',
    restore: () async {
      if (key != null) await keys.write(endpoint.id, key);
      await endpoints.save(endpoint.copyWith(hasApiKey: key != null));
    },
  );
}

@riverpod
Stream<List<ApiEndpoint>> endpointsStream(Ref ref) =>
    ref.watch(endpointRepositoryProvider).watchEndpoints();

/// id → endpoint, for keeping a selected endpoint in sync with edits.
@riverpod
Map<String, ApiEndpoint> endpointMap(Ref ref) {
  final endpoints = ref.watch(endpointsStreamProvider).value ?? const [];
  return {for (final e in endpoints) e.id: e};
}
