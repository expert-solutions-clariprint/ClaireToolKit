
// *********************************************************************
// * CLAIRE                                            Sylvain Benilan *
// * key.cl                                                            *
// * Copyright (C) 2004-2005 xl. All Rights Reserved                   *
// *********************************************************************

// *********************************************************************
// *   Part 1: DSA key                                                 *
// *   Part 2: RSA key                                                 *
// *   Part 3: EVP key                                                 *
// *   Part 4: key PEM encoding                                        *
// *   Part 5: key DER encoding                                        *
// *   Part 6: message digest                                          *
// *   Part 7: signing                                                 *
// *   Part 8: verfying                                                *
// *   Part 9: encrypt                                                 *
// *   Part 10: decrypt                                                *
// *   Part 11: RSA public/private encryption                          *
// *********************************************************************

// *********************************************************************
// *   Part 1: DSA key                                                 *
// *********************************************************************

// @cat Key pair
// This section describes methods that are used to create key pairs.
// A key pair is made of a public key known to everyone and a private or
// secret key known only to the recipient of a message. When someone wants
// to send a secure message to someone else, he uses recipient's public
// key to encrypt the message. The recipient then uses its private key to
// decrypt the message.\br
// An important element to the public key system is that the public and
// private keys are related in such a way that only the public key can be
// used to encrypt messages and only the corresponding private key can be
// used to decrypt them. Moreover, it is virtually impossible to deduce
// the private key if you know the public key.\br
// The Openssl CLAIRE module supports two kinds of key pairs :
// \ul
// \li RSA : Rivest-Shamir-Adleman, the name of its inventors
// \li DSA : Digital Signature Standard
// \/ul
// Such key pairs are the base of a Public Key Infrastructure : PKI.
// @cat


DSA* <: import()
(c_interface(DSA*,"DSA*"))

DSA <: freeable_object(dsa*:DSA*)

[free!(self:DSA) : void -> externC("DSA_free(self->dsa_star)")]

[DSA!(self:DSA*) : DSA => DSA(dsa* = self)]

[dsa_generate_key(self:DSA*) : DSA* ->
	if (externC("DSA_generate_key(self)", integer) != 1)
		openssl_error!(),
	self]

[dsa_generate_parameters_ex(dsa:DSA, nbits:(1 .. 4096)) : integer ->
	let rc := externC("DSA_generate_parameters_ex(dsa->dsa_star, nbits,NULL,0,NULL,NULL,NULL)",integer)
	in (if (rc != 1) openssl_error!(),
		rc)]

[dsa_generate_key(nbits:(1 .. 4096)) : DSA ->
	let x := externC("DSA_new()",DSA*)
	in (if (externC("(x == NULL ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		let dsa := DSA!(x)
		in (dsa_generate_parameters_ex(dsa, nbits),
			if (externC("DSA_generate_key(dsa->dsa_star)", integer) != 1)
				openssl_error!(),
			dsa))]

[dsa_size(self:DSA) : integer -> externC("DSA_size(self->dsa_star)",integer)]


// *********************************************************************
// *   Part 2: RSA key                                                 *
// *********************************************************************

RSA* <: import()
(c_interface(RSA*,"RSA*"))

RSA <: freeable_object(rsa*:RSA*)

[free!(self:RSA) : void -> externC("RSA_free(self->rsa_star)")]

[RSA!(self:RSA*) : RSA => RSA(rsa* = self)]

[rsa_generate_key_ex(nbits:integer) : RSA ->
	if (nbits < 512)
		error("RSA key size must be at least 512 bits (got ~A)", nbits),
	let x := externC("RSA_new()", RSA*)
	in (if (externC("(x == NULL ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		externC("
		BIGNUM *bn = BN_new();
		if (bn == NULL || BN_set_word(bn, RSA_F4) != 1 || RSA_generate_key_ex(x, nbits, bn, NULL) != 1) {
			if (bn) BN_free(bn);
			RSA_free(x);
			x = NULL;
		} else {
			BN_free(bn);
		}"),
		if (externC("(x == NULL ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		RSA!(x))]


[rsa_size(self:RSA) : integer -> externC("RSA_size(self->rsa_star)",integer)]

[rsa_check_key?(self:RSA) : boolean -> externC("RSA_check_key(self->rsa_star)",integer) = 1]

// *********************************************************************
// *   Part 3: EVP key                                                 *
// *********************************************************************

EVP_PKEY* <: import()
(c_interface(EVP_PKEY*, "EVP_PKEY*"))


key <: freeable_object(evp_key:EVP_PKEY*, src_rsa:RSA, src_dsa:DSA)

[free!(self:key) : void ->
	externC("if (self->evp_key) { EVP_PKEY_free(self->evp_key); self->evp_key = NULL; }")]

[key!() : key ->
	let pkey := externC("EVP_PKEY_new()", EVP_PKEY*)
	in (if (externC("(pkey == NULL ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		key(evp_key = pkey))]


[key!(rsa:RSA) : key ->
	let k := key!()
	in (k.src_rsa := rsa,
		if (externC("(EVP_PKEY_set1_RSA(k->evp_key, rsa->rsa_star) == 0 ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		k)]


[key!(dsa:DSA) : key ->
	let k := key!()
	in (k.src_dsa := dsa,
		if (externC("(EVP_PKEY_set1_DSA(k->evp_key, dsa->dsa_star) == 0 ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		k)]

// @doc Key pair
// rsa!(nbits) generates an RSA key pair (private and public keys) of the given size
// nbits.
[rsa!(nbits:integer) : key -> key!(rsa_generate_key_ex(nbits))]

// @doc Key pair
// dsa!(nbits) generates a DSA key pair (private and public keys) of the given size
// nbits.
[dsa!(nbits:(1 .. 4096)) : key -> key!(dsa_generate_key(nbits))]

// @doc Key pair
// key_size(self:key) returns the size of the given key.
[key_size(self:key) : integer -> externC("EVP_PKEY_size(self->evp_key)", integer)]
[key_bits(self:key) : integer -> externC("EVP_PKEY_bits(self->evp_key)", integer)]

// @doc Key pair
// key_type(self:key) returns the type of the given key which either "RSA", "DSA" or "DH",
// otherwise "<UNKNOWN KEY TYPE>" is returned.
[key_type(self:key) : string ->
	externC("int t = self->evp_key ? EVP_PKEY_base_id(self->evp_key) : 0"),
	if externC("(t == EVP_PKEY_RSA ? CTRUE : CFALSE)", boolean)
		"RSA"
	else if externC("(t == EVP_PKEY_DSA ? CTRUE : CFALSE)", boolean)
		"DSA"
	else if externC("(t == EVP_PKEY_DH ? CTRUE : CFALSE)", boolean)
		"DH"
	else "<UNKNOWN KEY TYPE>"]

self_print(self:key) : void ->
	printf("<~A key ~Sbits>", key_type(self), key_bits(self))


// *********************************************************************
// *   Part 4: key PEM encoding                                        *
// *********************************************************************


// @doc Key pair
// private2pem(self, algo, pass) returns a string containing a PEM password
// encoded version of the private key of the given key pair.
[private2pem(self:key, algo:CYPHERS, pass:string) : string ->
	if (externC("(EVP_get_cipherbyname(algo) == NULL ? CTRUE : CFALSE)", boolean))
		error("Unknown cipher ~A", algo),
	externC("BIO* bp = BIO_new(BIO_s_mem())"),
	if (externC("(bp == NULL ? CTRUE : CFALSE)", boolean))
		openssl_error!(),
	if (externC("(PEM_write_bio_PrivateKey(bp, self->evp_key, EVP_get_cipherbyname(algo),NULL,0,0,pass) == 0 ? CTRUE : CFALSE)", boolean))
		(externC("BIO_free(bp)"),
		openssl_error!()),
	let len := externC("BIO_ctrl_pending(bp)", integer)
	in (externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(len)"),
		externC("len = BIO_read(bp, ClEnv->buffer, len)"),
		externC("BIO_free(bp)"),
		copy(externC("ClEnv->buffer", string), len))]

// @doc Key pair
// private2pem(self, algo, pass) returns a string containing a PEM
// encoded version of the private key of the given key pair.
[private2pem(self:key) : string ->
	externC("BIO* bp = BIO_new(BIO_s_mem())"),
	if (externC("(bp == NULL ? CTRUE : CFALSE)", boolean))
		openssl_error!(),
	if (externC("(PEM_write_bio_PrivateKey(bp, self->evp_key, NULL,NULL,0,0,NULL) == 0 ? CTRUE : CFALSE)", boolean))
		(externC("BIO_free(bp)"),
		openssl_error!()),
	let len := externC("BIO_ctrl_pending(bp)", integer)
	in (externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(len)"),
		externC("len = BIO_read(bp, ClEnv->buffer, len)"),
		externC("BIO_free(bp)"),
		copy(externC("ClEnv->buffer", string), len))]

// @doc Key pair
// pem2private(pem) decodes a PEM encoded private key.
[pem2private(pem:string) : key -> pem2private(pem,"")]

// @doc Key pair
// pem2private(pem) decodes a PEM pasword encoded private key.
[pem2private(pem:string,pass:string) : key ->
	externC("BIO* bp = BIO_new(BIO_s_mem())"),
	if (externC("(bp == NULL ? CTRUE : CFALSE)", boolean))
		openssl_error!(),
	let len := length(pem),
		plen := length(pass),
		k := key!()
	in (externC("BIO_write(bp, pem, len)"),	
		if (externC("(PEM_read_bio_PrivateKey(bp, &k->evp_key, NULL,plen?(void*)pass:NULL) == NULL ? CTRUE : CFALSE)", boolean))
			(externC("BIO_free(bp)"),
			free!(k),
			openssl_error!()),
		externC("BIO_free(bp)"),
		k)]

// @doc Key pair
// public2pem(self) returns a string containing a PEM
// encoded version of the public key of the given key pair.
[public2pem(self:key) : string ->
	externC("BIO* bp = BIO_new(BIO_s_mem())"),
	if (externC("(bp == NULL ? CTRUE : CFALSE)", boolean))
		openssl_error!(),
	if (externC("(PEM_write_bio_PUBKEY(bp, self->evp_key) == 0 ? CTRUE : CFALSE)", boolean))
		(externC("BIO_free(bp)"),
		openssl_error!()),
	let len := externC("BIO_ctrl_pending(bp)", integer)
	in (externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(len)"),
		externC("len = BIO_read(bp, ClEnv->buffer, len)"),
		externC("BIO_free(bp)"),
		copy(externC("ClEnv->buffer", string), len))]

// @doc Key pair
// pem2public(pem) decodes a PEM encoded public key.
[pem2public(pem:string) : key ->
	externC("BIO* bp = BIO_new(BIO_s_mem())"),
	if (externC("(bp == NULL ? CTRUE : CFALSE)", boolean))
		openssl_error!(),
	let len := length(pem),
		k := key!()
	in (externC("BIO_write(bp, pem, len)"),	
		if (externC("(PEM_read_bio_PUBKEY(bp, &k->evp_key, NULL,NULL) == NULL ? CTRUE : CFALSE)", boolean))
			(externC("BIO_free(bp)"),
			free!(k),
			openssl_error!()),
		externC("BIO_free(bp)"),
		k)]

// *********************************************************************
// *   Part 5: key DER encoding                                        *
// *********************************************************************

// @doc Key pair
// i2d_public(self) returns a string containing a DER
// encoded version of the public key of the given key pair.
[i2d_public(self:key) : string ->
	let olen := externC("i2d_PublicKey(self->evp_key, NULL)", integer)
	in (if (olen <= 0) openssl_error!(),
		externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(olen)"),
		externC("unsigned char* buf = (unsigned char*)ClEnv->buffer"),
		let len := externC("i2d_PublicKey(self->evp_key, &buf)", integer)
		in (if (len <= 0) openssl_error!(),
			copy(externC("ClEnv->buffer", string), len)))]


// @doc Key pair
// i2d_private(self) returns a string containing a DER
// encoded version of the private key of the given key pair.
[i2d_private(self:key) : string ->
	let olen := externC("i2d_PrivateKey(self->evp_key, NULL)", integer)
	in (if (olen <= 0) openssl_error!(),
		externC("ClEnv->bufferStart()"),
		externC("ClEnv->pushAttempt(olen)"),
		externC("unsigned char* buf = (unsigned char*)ClEnv->buffer"),
		let len := externC("i2d_PrivateKey(self->evp_key, &buf)", integer)
		in (if (len <= 0) openssl_error!(),
			copy(externC("ClEnv->buffer", string), len)))]


// @doc Key pair
// d2i_public(self) decodes a DER encoded public key.
[d2i_public(self:string) : key ->
	let buf := self,
		len := length(self),
		x := key()
	in (if (externC("((x->evp_key = d2i_PublicKey(EVP_PKEY_RSA,NULL,(const unsigned char**)&buf,len)) == NULL)",integer) = 1)
			openssl_error!(),
		x)]

// @doc Key pair
// d2i_private(self) decodes a DER encoded private key.
[d2i_private(self:string) : key ->
	let buf := self,
		len := length(self),
		x := key()
	in (if (externC("((x->evp_key = d2i_AutoPrivateKey(NULL,(const unsigned char**)&buf,len)) == NULL)",integer) = 1)
			openssl_error!(),
		x)]


