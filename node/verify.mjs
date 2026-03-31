import { readFile } from 'node:fs/promises';
import { fileURLToPath } from 'node:url';
import path from 'node:path';
import { readCleartextMessage, readKey } from 'openpgp';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const fixtureDir = path.resolve(__dirname, '..', 'fixtures');

const publicKeyArmored = await readFile(path.join(fixtureDir, 'public_key.asc'), 'utf8');
const cleartextSignature = await readFile(
  path.join(fixtureDir, 'signed_before_expiry.asc'),
  'utf8',
);

const publicKey = await readKey({ armoredKey: publicKeyArmored });
const signedMessage = await readCleartextMessage({
  cleartextMessage: cleartextSignature,
});

const nowUnix = Math.floor(Date.now() / 1000);
const keyExpiration = await publicKey.getExpirationTime();
const signaturePacket = signedMessage.signature.packets[0];

let verifyPassed = false;
let error = null;

try {
  const result = await signedMessage.verify([publicKey]);
  verifyPassed = await result[0].verified;
} catch (e) {
  error = e?.message || String(e);
}

console.log(
  JSON.stringify(
    {
      engine: 'node-openpgpjs',
      fixture: 'signed_before_expiry.asc',
      nowUnix,
      keyExpiredNow: keyExpiration instanceof Date ? nowUnix > Math.floor(keyExpiration.getTime() / 1000) : false,
      keyExpiresAt: keyExpiration instanceof Date ? keyExpiration.toISOString() : null,
      signatureCreationTime: signaturePacket?.created?.toISOString?.() ?? null,
      signingKeyIds: signedMessage.getSigningKeyIDs().map((keyId) => keyId.toHex()),
      verifyPassed,
      error,
    },
    null,
    2,
  ),
);
