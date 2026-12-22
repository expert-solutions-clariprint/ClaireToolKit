# Openssl

`Openssl` est un wrapper CLAIRE autour des API OpenSSL (OpenSSL 1.1+/3.x).
Il est principalement utilisé avec le module `Http` pour la connectivité HTTPS.

## Fonctions principales

### `sclient!(addr:string, p:integer) : ssl_socket`
Crée un socket TLS connecté à `addr` sur le port `p`. La vérification de la
chaîne de certificats et du nom d'hôte est activée (`SSL_VERIFY_PEER`,
`SSL_set1_host`), avec TLS 1.2 minimum et ALPN HTTP/1.1.

`sclient!(addr, p, ca_file)` utilise `ca_file` comme bundle de CA de confiance
à la place des autorités système.

### `ssl_context!(cert_file:string, key_file:string) : ssl_context`
Crée le contexte serveur TLS 1.2+ à partir d'une chaîne de certificats PEM et
d'une clé privée PEM. `ssl_accept(socket, ctx)` effectue la poignée de main
côté serveur sur une connexion acceptée et retourne un `ssl_socket`.

### `hmac(algo:DIGEST_ALGORYTHMS, secret:string, data:string) : string`
Calcule un HMAC brut (octets) avec l'algorithme de digest demandé
(`"sha256"`, etc.).

### `aes_encrypt(input:port, out:port, key:string) : port`
Chiffre le contenu de `input` en AES-256-GCM et écrit dans `out` :
`IV (16 octets) || ciphertext || tag GCM (16 octets)`.
La clé doit faire **exactement 32 octets**.

### `aes_decrypt(input:port, out:port, key:string) : port`
Déchiffre le format produit par `aes_encrypt`, vérifie le tag GCM avant
d'écrire le clair dans `out`, et échoue si la clé ou les données sont altérées.

## Exemple AES

Voir `tests/aes.cl` pour un exemple complet de round-trip chiffrement/déchiffrement.

## Build et tests

Depuis la racine du dépôt (recommandé, le runner détecte la plateforme et
recompile le module) :

```sh
./scripts/run-tests.sh Openssl
```

Ou depuis le dossier du module :

```sh
claire -os 3 -cm
./Darwin-*/Openssl -f tests/aes.cl -q
./Darwin-*/Openssl -f tests/core.cl -q
```

Le dossier de plateforme créé par Claire dépend de la machine
(`Darwin-arm-g++…`, `Linux-x86_64-…`, etc.) ; adapter le motif `Darwin-*` à la
plateforme courante.

Les tests couvrent :

- `tests/aes.cl` : AES-256-GCM (round-trip, clé invalide, altération IV/chiffré/tag,
  données tronquées, données volumineuses) ;
- `tests/core.cl` : digests, HMAC-SHA256, RSA, PEM/DER, X509, PKCS#8, PKCS#12 et PKCS#7.

## Notes

- Les sources sont dans `source/`.
- Les fichiers C++ générés sont dans `csrc/`.
- La documentation HTML historique est archivée dans
  `archive/legacy-docs/Openssl/Openssl.html` ; ce README et les commentaires
  `@doc` des sources sont la référence actuelle.
- Les bibliothèques `-lssl -lcrypto` sont ajoutées par `init.cl`. Les chemins
  peuvent être surchargés avec `OPENSSL_INCLUDE_DIR` / `OPENSSL_LIB_DIR`
  (ou `OPENSSL_PREFIX`) ; sinon `pkg-config` est interrogé, puis les chemins
  système par défaut du compilateur.
