// *********************************************************************
// *   Part 6: PEM encoding                                            *
// *********************************************************************


//<sb> @doc X509
// X5092pem(self) returns a PEM encoded version of the given certificate.
[X5092pem(self:X509) : string ->
	externC("BIO* bp = BIO_new(BIO_s_mem())"),
	if (externC("(bp == NULL ? CTRUE : CFALSE)", boolean))
		openssl_error!(),
	if (externC("(PEM_write_bio_X509(bp, self->x509_star) == 0 ? CTRUE : CFALSE)", boolean))
		(externC("BIO_free(bp)"),
		openssl_error!()),
	let len := externC("BIO_ctrl_pending(bp)", integer)
	in (externC("ClEnv->bufferStart();ClEnv->pushAttempt(len)"),
		externC("len = BIO_read(bp, ClEnv->buffer, len)"),
		externC("BIO_free(bp)"),
		copy(externC("ClEnv->buffer", string), len))]

//<sb> @doc X509
// pem2X509(pem) creates a certificate from a PEM encoded version.
[pem2X509(pem:string) : X509 ->
	externC("BIO* bp = BIO_new(BIO_s_mem())"),
	if (externC("(bp == NULL ? CTRUE : CFALSE)", boolean))
		openssl_error!(),
	let len := length(pem),
		x := new(X509)
	in (externC("BIO_write(bp, pem, len)"),	
		if (externC("(PEM_read_bio_X509(bp, &x->x509_star, NULL,NULL) == NULL ? CTRUE : CFALSE)", boolean))
			(externC("BIO_free(bp)"),
			openssl_error!()),
		externC("BIO_free(bp)"),
		x)]


//<sb> @doc X509
// save_X509_pem(self, pem_file) saves a PEM encoded certificate in a file.
[save_X509_pem(self:X509, pem_file:string) : void ->
	let f := fopen(pem_file, "w"),
		pem := X5092pem(self)
	in (fwrite(pem, f),
		fclose(f))]

//<sb> @doc X509
// append_X509_pem(self, pem_file) appends a PEM encoded certificate to the given file.
[append_X509_pem(self:X509, pem_file:string) : void ->
	let f := fopen(pem_file, "a"),
		pem := X5092pem(self)
	in (fwrite(pem, f),
		fclose(f))]

//<sb> @doc X509
// load_X509_pem(pem_file) loads a list of certificate from a file of
// concatened PEM endoded X509 certificates.
[load_X509_pem(pem_file:string) : list[X509] ->
	if not(isfile?(pem_file))
		error("Openssl: certificate file not found: ~A", pem_file),
	let f := fopen(pem_file, "r"),
		s := make_string(256,' '),
		l := list<X509>()
	in (externC("BIO* bp = BIO_new(BIO_s_mem())"),
		while not(eof?(f))
			let n := fread(f, s)
			in externC("BIO_write(bp, s, n)"),	
		fclose(f),
		while true
			let x := new(X509),
				rc := externC("(PEM_read_bio_X509(bp, &x->x509_star, NULL,NULL))", integer)
			in (if (rc != 0) l :add x
				else break()),
		externC("BIO_free(bp)"),
		l)]
	

// *********************************************************************
// *   Part 7: signing certificate                                     *
// *********************************************************************



//<sb> @doc X509
// sign(self, k, algo) signs a certificate with a private key
// this should be the last operation made on the
// certificate, any other update on the data structure
// would invalidate the object's signature (i.e verify
// would failed).
sign(self:X509, k:key, algo:DIGEST_ALGORYTHMS) : void ->
	let a := (if (algo = "null") externC("(EVP_MD*)EVP_md_null()", EVP_MD*)
		else externC("(EVP_MD*)EVP_get_digestbyname(algo)", EVP_MD*))
	in (if (externC("(a == NULL ? CTRUE : CFALSE)", boolean))
			error("Unknown digest algorithm ~A", algo),
		if (externC("X509_sign(self->x509_star,k->evp_key,a)", integer) <= 0)
			openssl_error!())

//<sb> @doc X509
// sign(self, k) is equivalent to sign(self, k, "sha256").
sign(self:X509, k:key) : void => sign(self, k, "sha256")

//<sb> @doc X509
// verify(self, k) verifies that the key k was the one that signed the certificate.
verify(self:X509, k:key) : boolean ->
	(externC("X509_verify(self->x509_star,k->evp_key)", integer) = 1)

// *********************************************************************
// *   Part 8: certification path validation                           *
// *********************************************************************


//<sb> @doc X509
// Purposes supported for the X509 certficate verification.
VERIFY_PURPOSE :: {"sslclient", "sslserver", "nssslserver", "smimesign", "smimeencrypt", "ocsphelper", "any"}

//<sb> @doc X509
// Flags supported for the X509 certficate verification.
VERIFY_FLAGS :: {"ignore_critical", "issuer_checks", "crl_check", "crl_check_all"}

X509_STORE_CTX* <: import()
(c_interface(X509_STORE_CTX*,"X509_STORE_CTX*"))

last_error_string:string := ""

//<sb> openssl give us a callback that traces info at different level
// of verify process. debug messages are redirected to the trace port.
// see 'man openssl verify' for information on available flags
[verify_cb(ok:integer, ctx:X509_STORE_CTX*) : integer ->
	last_error_string := externC("(char*)X509_verify_cert_error_string(X509_STORE_CTX_get_error(ctx))", string),
	externC("ok", integer)]

//<sb> @doc X509
// General verifying process that support flags and purpose.
// Trusted is typicaly filled with local trusted CA certificates whereas untrusted
// is a chain of externaly supplied certificates that di facto can't be trusted.
// true is returned if the verification succeded and false is returned otherwise.
// In the later case one can get the information why the verification failed in
// self.verify_message.
verify(self:X509, trusted:list[X509], untrusted:list[X509],
			flags:subtype[VERIFY_FLAGS], purpose:VERIFY_PURPOSE) : boolean ->
	(externC("X509_STORE *store;X509_STORE_CTX *ctx"),
	externC("store = X509_STORE_new()"),
	externC("ctx = X509_STORE_CTX_new()"),
	//<sb> install the verify callback for verbose >= 0
	externC("X509_STORE_set_verify_cb_func(store, (int (*)(int, X509_STORE_CTX *))Openssl_verify_cb_integer1)"),
	externC("X509_STORE_set_default_paths(store)"),
	//<sb> handle flags
	let vflags := 0
	in (for f in flags
			case f
				({"ignore_critical"} externC("vflags |= X509_V_FLAG_IGNORE_CRITICAL"),
				{"issuer_checks"} externC("vflags |= X509_V_FLAG_CB_ISSUER_CHECK"),
				{"crl_check"} externC("vflags |= X509_V_FLAG_CRL_CHECK"),
				{"crl_check_all"} externC("vflags |= X509_V_FLAG_CRL_CHECK|X509_V_FLAG_CRL_CHECK_ALL")),
		externC("X509_STORE_set_flags(store, vflags)")),
	externC("STACK_OF(X509)* unt = sk_X509_new_null()"),
	//<sb> fill untrusted stack
	for co in untrusted
		let c := co as X509
		in externC("sk_X509_push(unt, c->x509_star)"),
	//<sb> setup verification purpose
	externC("int i = X509_PURPOSE_get_by_sname(purpose)"),
	if (externC("i", integer) < 0)
		error("~A seems to be an unsuported purpose argument for openssl verify ???", purpose),
	externC("X509_PURPOSE *xptmp = X509_PURPOSE_get0(i)"),
	externC("X509_STORE_set_purpose(store, X509_PURPOSE_get_id(xptmp))"),
	//<sb> init the verification context
	if (externC("X509_STORE_CTX_init(ctx, store, self->x509_star, unt)", integer) = 0)
		(externC("sk_X509_free(unt); X509_STORE_free(store); X509_STORE_CTX_free(ctx)"),
		openssl_error!()),
	for co in trusted
		let c := co as X509
		in externC("X509_STORE_add_cert(store, c->x509_star)"),
	//<sb> verify !
	let bad? := (externC("X509_verify_cert(ctx)", integer) = 0)
	in (externC("sk_X509_free(unt); X509_STORE_free(store); X509_STORE_CTX_free(ctx)"),
		if bad?
			(self.verify_message := last_error_string,
			self.valid? := false,
			false)
		else (self.verify_message := "certificate is valid",
				self.valid? := true,
				true)))

//<sb> @doc X509
// verify(self, trusted, untrusted) is equivalent to verify(self, trusted, untrusted, {}, "any").
verify(self:X509, trusted:list[X509], untrusted:list[X509]) : boolean =>
	verify(self, trusted, untrusted, {}, "any")


//<sb> verify helper (for command line and debug)
// self:	the certificate to be verified
// ca:		a single trusted root CA
// args:	a list of argument composed of optional
//          	- untrusted certificates as X509s
//				- restriction flags as strings
//          	- a verification pupose as string
verify(self:X509, ca:X509, args:listargs) : boolean ->
	let trusted := list<X509>(ca),
		untrusted := list<X509>(),
		flags := list<VERIFY_FLAGS>(),
		purpose := "any"
	in (for x in args
			case x
				(X509 untrusted :add x,
				VERIFY_FLAGS flags :add x,
				VERIFY_PURPOSE purpose := x,
				any error("~S is a wrong argument for verify", x)),
		verify(self, trusted, untrusted, flags, purpose))

