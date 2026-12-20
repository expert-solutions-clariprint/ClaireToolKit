// @doc
// AES-256-GCM authenticated encryption using the OpenSSL EVP API.
//
// The key must be exactly 32 bytes. The output format is:
//   IV (16 bytes) || ciphertext || GCM tag (16 bytes)
// The authentication tag is verified before any plaintext is written.

[private/aes_check_key(aes_key:string) : void ->
	if (length(aes_key) != 32)
		error("AES-256-GCM requires a 32-byte key (got ~A bytes)", length(aes_key))]

[private/aes_read_all(p:port) : string ->
	let res := "",
		chunk := fread(p, 4096)
	in (while ((length(chunk) > 0))
			(res :/+ chunk,
			chunk := fread(p, 4096)),
		res)]

[aes_encrypt(input:port, out:port, aes_key:string) : port ->
	aes_check_key(aes_key),
	let ctx := externC("EVP_CIPHER_CTX_new()", EVP_CIPHER_CTX*)
	in (try (
		if (externC("(ctx == NULL ? CTRUE : CFALSE)", boolean))
			error("AES: cannot allocate cipher context"),
		externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(16)"),
		if (externC("(RAND_bytes((unsigned char*)ClEnv->buffer, 16) == 1 ? CTRUE : CFALSE)", boolean) = false)
			error("AES: cannot generate random IV"),
		let iv := copy(externC("ClEnv->buffer", string), 16)
		in (fwrite(iv, out),
			if (externC("(EVP_EncryptInit_ex(ctx, EVP_aes_256_gcm(), NULL, NULL, NULL) == 1 ? CTRUE : CFALSE)", boolean) = false)
				openssl_error!(),
			if (externC("(EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_GCM_SET_IVLEN, 16, NULL) == 1 ? CTRUE : CFALSE)", boolean) = false)
				openssl_error!(),
			if (externC("(EVP_EncryptInit_ex(ctx, NULL, NULL, (const unsigned char*)aes_key, (const unsigned char*)iv) == 1 ? CTRUE : CFALSE)", boolean) = false)
				openssl_error!(),
			let done? := false
			in (while (not(done?))
					(let str := fread(input, 4096),
						slen := length(str)
					in (if (slen = 0)
							done? := true
						else
							(externC("ClEnv->bufferStart()"),
							externC("ClEnv->pushAttempt(slen + 32)"),
							let olen := 0
							in (externC("int _enc_outlen = 0;"),
								if (externC("(EVP_EncryptUpdate(ctx, (unsigned char*)ClEnv->buffer, &_enc_outlen, (const unsigned char*)str, slen) == 1 ? CTRUE : CFALSE)", boolean) = false)
									openssl_error!(),
								externC("olen = _enc_outlen;"),
								if (olen > 0)
									externC("out->puts((char*)ClEnv->buffer, olen)")))))),
			externC("ClEnv->bufferStart()"),
			externC("ClEnv->pushAttempt(32)"),
			let flen := 0
			in (externC("int _enc_flen = 0;"),
				if (externC("(EVP_EncryptFinal_ex(ctx, (unsigned char*)ClEnv->buffer, &_enc_flen) == 1 ? CTRUE : CFALSE)", boolean) = false)
					openssl_error!(),
				externC("flen = _enc_flen;"),
				if (flen > 0)
					externC("out->puts((char*)ClEnv->buffer, flen)")),
			externC("ClEnv->bufferStart()"),
			externC("ClEnv->pushAttempt(16)"),
			if (externC("(EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_GCM_GET_TAG, 16, ClEnv->buffer) == 1 ? CTRUE : CFALSE)", boolean) = false)
				openssl_error!(),
			externC("out->puts((char*)ClEnv->buffer, 16)"),
			externC("if (ctx) { EVP_CIPHER_CTX_free(ctx); ctx = NULL; }"),
			out))
		catch any (
			externC("if (ctx) { EVP_CIPHER_CTX_free(ctx); ctx = NULL; }"),
			close(exception!())))]

// @doc
// AES-256-GCM decryption. Reads IV (16 bytes), ciphertext and tag (16 bytes)
// from input. The tag is checked before writing plaintext to out.
[aes_decrypt(input:port, out:port, aes_key:string) : port ->
	aes_check_key(aes_key),
	let iv := fread(input, 16)
	in (if (length(iv) != 16)
			error("AES: truncated ciphertext (missing IV)"),
		let data := aes_read_all(input)
		in (if (length(data) < 16)
				error("AES: truncated ciphertext (missing authentication tag)"),
			let clen := length(data) - 16,
				ciphertext := (if (clen > 0) substring(data, 1, clen) else ""),
				tag := substring(data, clen + 1, length(data)),
				ctx := externC("EVP_CIPHER_CTX_new()", EVP_CIPHER_CTX*)
			in (try (
				if (externC("(ctx == NULL ? CTRUE : CFALSE)", boolean))
					error("AES: cannot allocate cipher context"),
				if (externC("(EVP_DecryptInit_ex(ctx, EVP_aes_256_gcm(), NULL, NULL, NULL) == 1 ? CTRUE : CFALSE)", boolean) = false)
					openssl_error!(),
				if (externC("(EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_GCM_SET_IVLEN, 16, NULL) == 1 ? CTRUE : CFALSE)", boolean) = false)
					openssl_error!(),
				if (externC("(EVP_DecryptInit_ex(ctx, NULL, NULL, (const unsigned char*)aes_key, (const unsigned char*)iv) == 1 ? CTRUE : CFALSE)", boolean) = false)
					openssl_error!(),
				if (externC("(EVP_CIPHER_CTX_ctrl(ctx, EVP_CTRL_GCM_SET_TAG, 16, (void*)tag) == 1 ? CTRUE : CFALSE)", boolean) = false)
					openssl_error!(),
				externC("ClEnv->bufferStart()"),
				externC("ClEnv->pushAttempt(clen + 32)"),
				let plen := 0
				in (externC("int _dec_plen = 0;"),
					if (externC("(EVP_DecryptUpdate(ctx, (unsigned char*)ClEnv->buffer, &_dec_plen, (const unsigned char*)ciphertext, clen) == 1 ? CTRUE : CFALSE)", boolean) = false)
						openssl_error!(),
					externC("plen = _dec_plen;"),
					let plain := copy(externC("ClEnv->buffer", string), plen)
					in (externC("ClEnv->bufferStart()"),
						externC("ClEnv->pushAttempt(32)"),
						let flen := 0
						in (externC("int _dec_flen = 0;"),
							if (externC("(EVP_DecryptFinal_ex(ctx, (unsigned char*)ClEnv->buffer, &_dec_flen) == 1 ? CTRUE : CFALSE)", boolean) = false)
								error("AES-GCM authentication failed (wrong key or corrupted data)"),
							externC("flen = _dec_flen;"),
							if (flen > 0)
								plain :/+ copy(externC("ClEnv->buffer", string), flen),
							externC("if (ctx) { EVP_CIPHER_CTX_free(ctx); ctx = NULL; }"),
							if (length(plain) > 0)
								fwrite(plain, out),
							out))))
				catch any (
					externC("if (ctx) { EVP_CIPHER_CTX_free(ctx); ctx = NULL; }"),
					close(exception!())))))]
