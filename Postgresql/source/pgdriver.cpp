//*********************************************************************
//* Postgresql                                         Sylvain Benilan *
//* Copyright (C) 2005 xl. All Rights Reserved                        *
//*********************************************************************

#include <claire.h>
#include <Kernel.h>
#include <Core.h>
#include <Db.h>
#include <Postgresql.h>
#include <pgdriver.h>
#include <string.h>

// Connect using keyword/value arrays so that user, password, host and dbname
// values never need to be concatenated into a connection string.
extern "C" PGconn* pg_connect_params(const char* dbname, const char* host,
                                     const char* user, const char* password)
{
	const char* keywords[8];
	const char* values[8];
	char hostbuf[256];
	const char* hostpart = host;
	const char* portpart = NULL;
	int i = 0;
	if (host && *host) {
		const char* colon = strrchr(host, ':');
		if (colon != NULL && strchr(host, ':') == colon) {
			size_t hl = (size_t)(colon - host);
			if (hl > 0 && hl < sizeof(hostbuf)) {
				memcpy(hostbuf, host, hl);
				hostbuf[hl] = 0;
				hostpart = hostbuf;
				portpart = colon + 1;
			}
		}
	}
	keywords[i] = "dbname"; values[i++] = dbname;
	if (hostpart && *hostpart) { keywords[i] = "host"; values[i++] = hostpart; }
	if (portpart && *portpart) { keywords[i] = "port"; values[i++] = portpart; }
	if (user && *user) { keywords[i] = "user"; values[i++] = user; }
	if (password && *password) { keywords[i] = "password"; values[i++] = password; }
	keywords[i] = "connect_timeout"; values[i++] = "2";
	keywords[i] = NULL; values[i] = NULL;
	return PQconnectdbParams(keywords, values, 0);
}

// Escape a chunk with the connection encoding/standard_conforming_strings
// aware libpq routine. The caller owns the returned buffer and must free it.
extern "C" int pg_escape_string_alloc(PGconn* conn, const char* input, int len,
                                      char** output)
{
	*output = NULL;
	if (len <= 0)
		return 0;
	if (conn == NULL)
		return -1;
	char* escaped = (char*)malloc((size_t)len * 2 + 1);
	if (escaped == NULL)
		return -1;
	int error = 0;
	size_t outlen = PQescapeStringConn(conn, escaped, input, (size_t)len, &error);
	if (error) {
		free(escaped);
		return -1;
	}
	*output = escaped;
	return (int)outlen;
}

// Decode PostgreSQL bytea text (hex or escape format) into a blob port
// using libpq's official allocator-aware routine.
extern "C" void pg_unescape_bytea_to_blob(const char* input, blob* target)
{
	if (target == NULL || input == NULL)
		return;
	size_t outlen = 0;
	unsigned char* decoded = PQunescapeBytea((const unsigned char*)input, &outlen);
	if (decoded == NULL) {
		Ctracef("Postgresql: invalid bytea value\n");
		return;
	}
	target->puts((void*)decoded, (CL_INT)outlen);
	PQfreemem(decoded);
}
