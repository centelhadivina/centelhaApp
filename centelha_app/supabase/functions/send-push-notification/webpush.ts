// Zero-dependency Web Push (RFC 8291 aes128gcm + RFC 8292 VAPID ES256)
// built strictly on the standard Web Crypto API for Deno / Supabase Edge Runtime.

export interface PushSubscriptionKeys {
  p256dh: string;
  auth: string;
}

export interface PushSubscriptionRecord {
  endpoint: string;
  keys: PushSubscriptionKeys;
}

export interface VapidConfig {
  subject: string;
  publicKey: string;
  privateKey: string;
}

export interface WebPushResult {
  ok: boolean;
  status: number;
  gone: boolean;
  body: string;
}

const textEncoder = new TextEncoder();

export function base64UrlToUint8Array(base64Url: string): Uint8Array {
  const padding = "=".repeat((4 - (base64Url.length % 4)) % 4);
  const base64 = (base64Url + padding).replace(/-/g, "+").replace(/_/g, "/");
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) {
    bytes[i] = binary.charCodeAt(i);
  }
  return bytes;
}

export function uint8ArrayToBase64Url(bytes: Uint8Array): string {
  let binary = "";
  for (let i = 0; i < bytes.length; i++) {
    binary += String.fromCharCode(bytes[i]);
  }
  return btoa(binary).replace(/\+/g, "-").replace(/\//g, "_").replace(/=+$/, "");
}

function concatBytes(...arrays: Uint8Array[]): Uint8Array {
  let total = 0;
  for (const arr of arrays) total += arr.length;
  const out = new Uint8Array(total);
  let offset = 0;
  for (const arr of arrays) {
    out.set(arr, offset);
    offset += arr.length;
  }
  return out;
}

async function importVapidPrivateKey(
  publicKeyB64: string,
  privateKeyB64: string,
): Promise<CryptoKey> {
  const pub = base64UrlToUint8Array(publicKeyB64);
  if (pub.length !== 65 || pub[0] !== 0x04) {
    throw new Error("VAPID_PUBLIC_KEY deve ser uma chave P-256 uncompressed (65 bytes).");
  }
  const priv = base64UrlToUint8Array(privateKeyB64);
  if (priv.length !== 32) {
    throw new Error("VAPID_PRIVATE_KEY deve ter 32 bytes.");
  }

  const jwk: JsonWebKey = {
    kty: "EC",
    crv: "P-256",
    x: uint8ArrayToBase64Url(pub.slice(1, 33)),
    y: uint8ArrayToBase64Url(pub.slice(33, 65)),
    d: uint8ArrayToBase64Url(priv),
    ext: true,
  };

  return await crypto.subtle.importKey(
    "jwk",
    jwk,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
}

export async function createVapidAuthHeader(
  endpoint: string,
  vapid: VapidConfig,
  expirationSeconds = 12 * 3600,
): Promise<string> {
  const origin = new URL(endpoint).origin;
  const exp = Math.floor(Date.now() / 1000) + expirationSeconds;

  const headerB64 = uint8ArrayToBase64Url(
    textEncoder.encode(JSON.stringify({ typ: "JWT", alg: "ES256" })),
  );
  const payloadB64 = uint8ArrayToBase64Url(
    textEncoder.encode(JSON.stringify({ aud: origin, exp, sub: vapid.subject })),
  );

  const signingInput = `${headerB64}.${payloadB64}`;
  const signingKey = await importVapidPrivateKey(vapid.publicKey, vapid.privateKey);
  const signatureBuf = await crypto.subtle.sign(
    { name: "ECDSA", hash: "SHA-256" },
    signingKey,
    textEncoder.encode(signingInput),
  );

  const jwt = `${signingInput}.${uint8ArrayToBase64Url(new Uint8Array(signatureBuf))}`;
  return `vapid t=${jwt}, k=${vapid.publicKey}`;
}

export async function encryptWebPushPayload(
  payload: string | Uint8Array,
  p256dhB64: string,
  authB64: string,
): Promise<Uint8Array> {
  const plaintext = typeof payload === "string" ? textEncoder.encode(payload) : payload;
  const uaPublicBytes = base64UrlToUint8Array(p256dhB64);
  const authSecret = base64UrlToUint8Array(authB64);

  if (uaPublicBytes.length !== 65 || uaPublicBytes[0] !== 0x04) {
    throw new Error("Chave p256dh inválida.");
  }
  if (authSecret.length !== 16) {
    throw new Error("Chave auth inválida.");
  }

  // 1. Par de chaves ECDH efêmero do servidor
  const asKeyPair = await crypto.subtle.generateKey(
    { name: "ECDH", namedCurve: "P-256" },
    true,
    ["deriveBits"],
  );
  const asPublicBytes = new Uint8Array(
    await crypto.subtle.exportKey("raw", asKeyPair.publicKey),
  );

  // 2. Importa chave pública do dispositivo e deriva segredo compartilhado ECDH
  const uaPublicKey = await crypto.subtle.importKey(
    "raw",
    uaPublicBytes,
    { name: "ECDH", namedCurve: "P-256" },
    false,
    [],
  );
  const ecdhSecret = new Uint8Array(
    await crypto.subtle.deriveBits(
      { name: "ECDH", public: uaPublicKey },
      asKeyPair.privateKey,
      256,
    ),
  );

  // 3. RFC 8291 §3.3: IKM = HKDF(salt=auth_secret, ikm=ecdh_secret, info="WebPush: info\0" || ua_public || as_public, L=32)
  const ecdhKey = await crypto.subtle.importKey("raw", ecdhSecret, "HKDF", false, [
    "deriveBits",
  ]);
  const keyInfo = concatBytes(
    textEncoder.encode("WebPush: info\0"),
    uaPublicBytes,
    asPublicBytes,
  );
  const ikm = new Uint8Array(
    await crypto.subtle.deriveBits(
      { name: "HKDF", hash: "SHA-256", salt: authSecret, info: keyInfo },
      ecdhKey,
      256,
    ),
  );

  // 4. RFC 8188 / RFC 8291 §3.4: CEK (16 bytes) e NONCE (12 bytes) com salt aleatório de 16 bytes
  const salt = crypto.getRandomValues(new Uint8Array(16));
  const ikmKey = await crypto.subtle.importKey("raw", ikm, "HKDF", false, [
    "deriveBits",
  ]);

  const cekBytes = new Uint8Array(
    await crypto.subtle.deriveBits(
      {
        name: "HKDF",
        hash: "SHA-256",
        salt,
        info: textEncoder.encode("Content-Encoding: aes128gcm\0"),
      },
      ikmKey,
      128,
    ),
  );
  const nonceBytes = new Uint8Array(
    await crypto.subtle.deriveBits(
      {
        name: "HKDF",
        hash: "SHA-256",
        salt,
        info: textEncoder.encode("Content-Encoding: nonce\0"),
      },
      ikmKey,
      96,
    ),
  );

  // 5. Cifra com AES-128-GCM adicionando delimitador final 0x02
  const cek = await crypto.subtle.importKey("raw", cekBytes, "AES-GCM", false, [
    "encrypt",
  ]);
  const paddedPlaintext = concatBytes(plaintext, new Uint8Array([0x02]));
  const ciphertext = new Uint8Array(
    await crypto.subtle.encrypt(
      { name: "AES-GCM", iv: nonceBytes },
      cek,
      paddedPlaintext,
    ),
  );

  // 6. Cabeçalho aes128gcm: salt (16B) || rs (4B BE) || idlen (1B=65) || as_public (65B) || ciphertext
  const rsHeader = new Uint8Array(5);
  const view = new DataView(rsHeader.buffer);
  view.setUint32(0, 4096, false);
  rsHeader[4] = asPublicBytes.length;

  return concatBytes(salt, rsHeader, asPublicBytes, ciphertext);
}

export async function sendWebPush(
  subscription: PushSubscriptionRecord,
  payloadJson: string,
  vapid: VapidConfig,
  ttlSeconds = 86400,
): Promise<WebPushResult> {
  const [authHeader, encryptedBody] = await Promise.all([
    createVapidAuthHeader(subscription.endpoint, vapid),
    encryptWebPushPayload(payloadJson, subscription.keys.p256dh, subscription.keys.auth),
  ]);

  const response = await fetch(subscription.endpoint, {
    method: "POST",
    headers: {
      Authorization: authHeader,
      "Content-Type": "application/octet-stream",
      "Content-Encoding": "aes128gcm",
      TTL: String(ttlSeconds),
      Urgency: "normal",
    },
    body: encryptedBody,
  });

  const body = await response.text().catch(() => "");
  return {
    ok: response.ok,
    status: response.status,
    gone: response.status === 404 || response.status === 410,
    body,
  };
}
