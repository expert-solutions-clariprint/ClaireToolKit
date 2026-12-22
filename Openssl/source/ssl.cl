// *********************************************************************
// * CLAIRE                                            Sylvain Benilan *
// * ssl.cl                                                            *
// * Copyright (C) 2004-2005 xl. All Rights Reserved                   *
// *********************************************************************


// *********************************************************************
// *   Part 1: model                                                   *
// *********************************************************************

SSL* <: import()
(c_interface(SSL*, "SSL*"))

SSL_CTX* <: import()
(c_interface(SSL_CTX*, "SSL_CTX*"))


ssl_socket <: socket(ssl*:SSL*, ssl_ctx*:SSL_CTX*)

ssl_context <: freeable_object(context:SSL_CTX*)

INIT_SSL:boolean := false

init_ssl_lib() : void ->
	(if not(INIT_SSL)
		(if (externC("(OPENSSL_init_ssl(0, NULL) == 1 ? CTRUE : CFALSE)", boolean) = false)
			error("Openssl: unable to initialize OpenSSL"),
		INIT_SSL := true))


[private/ssl_socket_cleanup(self:ssl_socket) : void ->
	externC("if (self->ssl_star) { SSL_shutdown(self->ssl_star); SSL_free(self->ssl_star); self->ssl_star = NULL; }"),
	externC("if (self->ssl_ctx_star) { SSL_CTX_free(self->ssl_ctx_star); self->ssl_ctx_star = NULL; }"),
	externC("if (self->fd >= 0) { shutdown(self->fd, SHUT_RDWR); close(self->fd); self->fd = -1; }")]


check_peer_certificate_against_host(self:ssl_socket) : void ->
	(if externC("(SSL_get_verify_result(self->ssl_star) != X509_V_OK ? CTRUE : CFALSE)", boolean)
		error("Peer certificate of ~S doesn't verify", self),
	externC("X509 *peer = SSL_get_peer_certificate(self->ssl_star)"),
	if (externC("(peer == NULL ? CTRUE : CFALSE)", boolean))
		error("Peer did not present a certificate"),
	externC("char peer_CN[256]"),
	if (externC("(X509_NAME_get_text_by_NID(X509_get_subject_name(peer), NID_commonName, peer_CN, sizeof(peer_CN)) < 0 ? CTRUE : CFALSE)", boolean))
		(externC("X509_free(peer)"),
		error("Peer certificate has no common name")),
	let peer_cn := copy(externC("peer_CN", string))
	in (externC("X509_free(peer)"),
		if (lower(peer_cn) != lower(self.Core/address))
			error("Common name doesn't match host name on ~S", self)))

// @doc SSL
// sclient_connect builds a TLS client socket; ca_file may hold a custom CA bundle.
[private/sclient_connect(addr:string, p:integer, ca_file:string) : ssl_socket ->
	let s := ssl_socket(
				Core/address = addr,
				Core/fd = Core/connect(addr, p),
				Core/tcpport = p,
				ssl* = externC("NULL", SSL*),
				ssl_ctx* = externC("NULL", SSL_CTX*))
	in (try (
		externC("fcntl(s->fd, F_SETFL, fcntl(s->fd, F_GETFL) & ~O_NONBLOCK);"),
		init_ssl_lib(),
		externC("const SSL_METHOD *meth = TLS_method();"),
		if (externC("(meth == NULL ? CTRUE : CFALSE)", boolean))
			error("Couldn't create SSL method for ~A:~S", addr, p),
		externC("s->ssl_ctx_star = SSL_CTX_new(meth);"),
		if (externC("(s->ssl_ctx_star == NULL ? CTRUE : CFALSE)", boolean))
			error("Couldn't create SSL context for ~A:~S", addr, p),
		if (externC("(SSL_CTX_set_min_proto_version(s->ssl_ctx_star, TLS1_2_VERSION) != 1 ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		externC("SSL_CTX_set_options(s->ssl_ctx_star, SSL_OP_NO_SSLv2 | SSL_OP_NO_SSLv3);"),
		externC("s->ssl_star = SSL_new(s->ssl_ctx_star);"),
		if (externC("(s->ssl_star == NULL ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		if (externC("(SSL_set_tlsext_host_name(s->ssl_star, s->address) != 1 ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		externC("unsigned char alpn_protos[] = { 8, 'h','t','t','p','/','1','.','1' };"),
		if (externC("(SSL_CTX_set_alpn_protos(s->ssl_ctx_star, alpn_protos, sizeof(alpn_protos)) != 0 ? CTRUE : CFALSE)", boolean))
			error("ALPN setup failed for ~A:~S", addr, p),
		externC("BIO* sbio = BIO_new_socket(s->fd, BIO_NOCLOSE);"),
		if (externC("(sbio == NULL ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		externC("SSL_set_bio(s->ssl_star, sbio, sbio);"),
		externC("SSL_CTX_set_verify(s->ssl_ctx_star, SSL_VERIFY_PEER, NULL);"),
		if (length(ca_file) > 0)
			(if (externC("(SSL_CTX_load_verify_locations(s->ssl_ctx_star, ca_file, NULL) != 1 ? CTRUE : CFALSE)", boolean))
				openssl_error!())
		else if (externC("(SSL_CTX_set_default_verify_paths(s->ssl_ctx_star) != 1 ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		if (externC("(SSL_set1_host(s->ssl_star, s->address) != 1 ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		if (externC("SSL_connect(s->ssl_star)", integer) <= 0)
			openssl_error!(),
		if (externC("(SSL_get_verify_result(s->ssl_star) != X509_V_OK ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		s)
		catch any (
			ssl_socket_cleanup(s),
			close(exception!())))]

// @doc SSL
// sclient!(addr, p) creates a TLS socket connected to addr on port p.
// Certificate chain and hostname verification are enabled (TLS >= 1.2).
claire/sclient!(addr:string, p:integer) : ssl_socket ->
	sclient_connect(addr, p, "")

// @doc SSL
// sclient!(addr, p, ca_file) uses ca_file as the trusted CA bundle.
claire/sclient!(addr:string, p:integer, ca_file:string) : ssl_socket ->
	sclient_connect(addr, p, ca_file)

// @doc SSL
// ssl_context!(cert_file, key_file) creates a server TLS context.
[ssl_context!(cert_file:string, key_file:string) : ssl_context ->
	if not(isfile?(cert_file))
		error("Openssl: certificate file not found: ~A", cert_file),
	if not(isfile?(key_file))
		error("Openssl: private key file not found: ~A", key_file),
	init_ssl_lib(),
	let ctx := externC("SSL_CTX_new(TLS_server_method())", SSL_CTX*)
	in (if (externC("(ctx == NULL ? CTRUE : CFALSE)", boolean))
			openssl_error!(),
		if (externC("(SSL_CTX_set_min_proto_version(ctx, TLS1_2_VERSION) != 1 ? CTRUE : CFALSE)", boolean))
			(externC("SSL_CTX_free(ctx)"),
			openssl_error!()),
		externC("SSL_CTX_set_options(ctx, SSL_OP_NO_SSLv2 | SSL_OP_NO_SSLv3);"),
		if (externC("(SSL_CTX_use_certificate_chain_file(ctx, cert_file) != 1 ? CTRUE : CFALSE)", boolean))
			(externC("SSL_CTX_free(ctx)"),
			openssl_error!()),
		if (externC("(SSL_CTX_use_PrivateKey_file(ctx, key_file, SSL_FILETYPE_PEM) != 1 ? CTRUE : CFALSE)", boolean))
			(externC("SSL_CTX_free(ctx)"),
			openssl_error!()),
		if (externC("(SSL_CTX_check_private_key(ctx) != 1 ? CTRUE : CFALSE)", boolean))
			(externC("SSL_CTX_free(ctx)"),
			openssl_error!()),
		ssl_context(context = ctx))]

[free!(self:ssl_context) : void ->
	externC("if (self->context) { SSL_CTX_free(self->context); self->context = NULL; }")]

// @doc SSL
// ssl_accept(c, ctx) performs the server TLS handshake on an accepted socket.
[ssl_accept(c:socket, ctx:ssl_context) : ssl_socket ->
	let s := ssl_socket(
				Core/address = c.Core/address,
				Core/fd = c.Core/fd,
				Core/tcpport = c.Core/tcpport,
				ssl* = externC("NULL", SSL*),
				ssl_ctx* = externC("NULL", SSL_CTX*))
	in (c.Core/fd := -1,
		try (
			externC("s->ssl_star = SSL_new(ctx->context);"),
			if (externC("(s->ssl_star == NULL ? CTRUE : CFALSE)", boolean))
				openssl_error!(),
			externC("BIO* sbio = BIO_new_socket(s->fd, BIO_NOCLOSE);"),
			if (externC("(sbio == NULL ? CTRUE : CFALSE)", boolean))
				openssl_error!(),
			externC("SSL_set_bio(s->ssl_star, sbio, sbio);"),
			if (externC("SSL_accept(s->ssl_star)", integer) <= 0)
				openssl_error!(),
			s)
			catch any (
				ssl_socket_cleanup(s),
				close(exception!())))]


read_port(self:ssl_socket, buf:char*, len:integer) : integer ->
	let r := 0,
		done? := false
	in (while (r < len & not(done?))
			(let n := externC("SSL_read(self->ssl_star, buf + r, len - r)", integer)
			in (if (n > 0)
					r :+ n
				else
					let e := externC("SSL_get_error(self->ssl_star, n)", integer)
					in (if (e = externC("SSL_ERROR_ZERO_RETURN", integer))
							(self.Core/eof_reached? := true,
							done? := true)
						else if (e = externC("SSL_ERROR_WANT_READ", integer) | e = externC("SSL_ERROR_WANT_WRITE", integer))
							none
						else if (e = externC("SSL_ERROR_SYSCALL", integer) & externC("(errno == EINTR ? CTRUE : CFALSE)", boolean))
							none
						else
							(openssl_error!(),
							done? := true)))),
		r)

write_port(self:ssl_socket, buf:char*, len:integer) : integer ->
	let r := 0
	in (while (r < len)
			(let n := externC("SSL_write(self->ssl_star, buf + r, len - r)", integer)
			in (if (n > 0)
					r :+ n
				else
					let e := externC("SSL_get_error(self->ssl_star, n)", integer)
					in (if (e = externC("SSL_ERROR_WANT_READ", integer) | e = externC("SSL_ERROR_WANT_WRITE", integer))
							none
						else if (e = externC("SSL_ERROR_SYSCALL", integer) & externC("(errno == EINTR ? CTRUE : CFALSE)", boolean))
							none
						else openssl_error!()))),
		r)


close_port(self:ssl_socket) : void ->
	ssl_socket_cleanup(self)
