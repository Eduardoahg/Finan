import 'dart:convert';

import 'package:cryptography/cryptography.dart';

import '../domain/update_manifest.dart';

/// Whether the text of `finan-update.json` was signed with the private key of
/// [publicKey] (Ed25519, base64). That key is not in GitHub, so controlling
/// the repository is not enough to give the app another installer.
Future<bool> isSignedUpdate(String text, String publicKey) async {
  try {
    final json = jsonDecode(text);
    final message = updateSignedBytes(json);
    if (message == null) return false;
    if (json case {'signature': final String signature}) {
      return await Ed25519().verify(
        message,
        signature: Signature(
          base64Decode(signature),
          publicKey: SimplePublicKey(base64Decode(publicKey), type: KeyPairType.ed25519),
        ),
      );
    }
    return false;
  } on FormatException {
    return false;
  } on ArgumentError {
    return false;
  }
}
