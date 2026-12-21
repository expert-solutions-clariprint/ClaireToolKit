//*********************************************************************
//* Postgresql                                         Sylvain Benilan *
//* Copyright (C) 2005 xl. All Rights Reserved                        *
//*********************************************************************

#ifndef __PGDRIVER_H__
#define __PGDRIVER_H__

#include <libpq-fe.h>
#include <stddef.h>

class blob;

extern "C" PGconn* pg_connect_params(const char* dbname, const char* host,
                                     const char* user, const char* password);
extern "C" int pg_escape_string_alloc(PGconn* conn, const char* input, int len,
                                      char** output);
extern "C" void pg_unescape_bytea_to_blob(const char* input, blob* target);

#endif
