import 'dart:convert';

import '../env/app_facade.dart';
import '../state/relay_reply.dart';
import 'transport.dart';
import 'vault.dart';

/// Owns the POST to the decision endpoint. Caches a successful
/// URL+expiry into the [Vault] so a later launch can fall back
/// when the network blip prevents a fresh fetch.
class RelayClient {
  final Vault _vault;

  RelayClient(this._vault);

  Future<RelayReply> dispatch(Map<String, dynamic> payload) async {
    final endpoint = AppFacade.relayUrl;
    if (endpoint.isEmpty) {
      return const RelayReply.failure('relay-url-missing');
    }

    try {
      final response = await transport
          .post(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(AppFacade.relayRequestTimeout);

      if (response.statusCode != 200) {
        return RelayReply.failure('http-${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return const RelayReply.failure('bad-shape');
      }
      final reply = RelayReply.fromJson(decoded);
      if (reply.ok && reply.target != null && reply.target!.isNotEmpty) {
        await _vault.writeSavedTarget(reply.target!);
        if (reply.expiresAt != null) {
          await _vault.setTargetExpiresAt(reply.expiresAt!);
        }
      }
      return reply;
    } catch (error) {
      return RelayReply.failure(error.toString());
    }
  }

  Future<String?> cachedTarget() => _vault.readSavedTarget();
}
