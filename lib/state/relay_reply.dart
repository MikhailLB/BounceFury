/// Remote configuration response model.
///
/// Encapsulates routing instructions and optional expiration timestamp.
class RelayReply {
  final bool ok;
  final String? target;
  final int? expiresAt;
  final String? note;

  const RelayReply({
    required this.ok,
    this.target,
    this.expiresAt,
    this.note,
  });

  factory RelayReply.fromJson(Map<String, dynamic> json) {
    return RelayReply(
      ok: json['ok'] as bool? ?? false,
      target: json['url'] as String?,
      expiresAt: json['expires'] as int?,
      note: json['message'] as String?,
    );
  }

  const RelayReply.failure(String reason)
      : ok = false,
        target = null,
        expiresAt = null,
        note = reason;
}
