import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../env/app_facade.dart';
import '../state/relay_reply.dart';
import 'transport.dart';
import 'vault.dart';

/// Client for fetching remote configuration and routing decisions.
class RelayClient {
  final Vault _vault;

  RelayClient(this._vault);

  Future<RelayReply> dispatch(Map<String, dynamic> payload) async {
    final endpoint = AppFacade.relayUrl;
    if (endpoint.isEmpty) {
      if (kDebugMode) {
        debugPrint('[RelayClient] Error: endpoint URL is empty');
      }
      return const RelayReply.failure('endpoint-url-missing');
    }

    try {
      if (kDebugMode) {
        debugPrint('[RelayClient] Dispatching request to $endpoint...');
      }

      final response = await transport
          .post(
            Uri.parse(endpoint),
            headers: const {'Content-Type': 'application/json'},
            body: jsonEncode(payload),
          )
          .timeout(AppFacade.relayRequestTimeout);

      if (kDebugMode) {
        debugPrint(
          '[RelayClient] Response (${response.statusCode}): ${response.body}',
        );
      }

      if (response.statusCode != 200) {
        return RelayReply.failure('http-${response.statusCode}');
      }

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        if (kDebugMode) {
          debugPrint('[RelayClient] Error: response body is not a JSON map');
        }
        return const RelayReply.failure('bad-shape');
      }

      final reply = RelayReply.fromJson(decoded);
      if (kDebugMode) {
        debugPrint(
          '[RelayClient] Parsed reply: ok=${reply.ok}, target=${reply.target}, note=${reply.note}',
        );
      }

      if (reply.ok && reply.target != null && reply.target!.isNotEmpty) {
        await _vault.writeSavedTarget(reply.target!);
        if (reply.expiresAt != null) {
          await _vault.setTargetExpiresAt(reply.expiresAt!);
        }
      }
      return reply;
    } catch (error) {
      if (kDebugMode) {
        debugPrint('[RelayClient] Request failed with error: $error');
      }
      return RelayReply.failure(error.toString());
    }
  }

  Future<String?> cachedTarget() => _vault.readSavedTarget();
}
