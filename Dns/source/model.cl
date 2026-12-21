

T_A			:: 1		/* host address */
T_NS		:: 2		/* authoritative server */
T_MD		:: 3		/* mail destination */
T_MF		:: 4		/* mail forwarder */
T_CNAME		:: 5		/* canonical name */
T_SOA		:: 6		/* start of authority zone */
T_MB		:: 7		/* mailbox domain name */
T_MG		:: 8		/* mail group member */
T_MR		:: 9		/* mail rename name */
T_NULL		:: 10		/* null resource record */
T_WKS		:: 11		/* well known service */
T_PTR		:: 12		/* domain name pointer */
T_HINFO		:: 13		/* host information */
T_MINFO		:: 14		/* mailbox information */
T_MX		:: 15		/* mail routing information */
T_TXT		:: 16		/* text strings */
T_RP		:: 17		/* responsible person */
T_AFSDB		:: 18		/* AFS cell database */
T_X25		:: 19		/* X_25 calling address */
T_ISDN		:: 20		/* ISDN calling address */
T_RT		:: 21		/* router */
T_NSAP		:: 22		/* NSAP address */
T_NSAP_PTR	:: 23		/* reverse NSAP lookup (deprecated) */
T_SIG		:: 24		/* security signature */
T_KEY		:: 25		/* security key */
T_PX		:: 26		/* X.400 mail mapping */
T_GPOS		:: 27		/* geographical position (withdrawn) */
T_AAAA		:: 28		/* IP6 Address */
T_LOC		:: 29		/* Location Information */
	/* non standard */
T_UINFO		:: 100		/* user (finger) information */
T_UID		:: 101		/* user ID */
T_GID		:: 102		/* group ID */
T_UNSPEC	:: 103		/* Unspecified format (binary data) */
	/* Query type values which do not appear in resource records */
T_AXFR		:: 252		/* transfer zone of authority */
T_MAILB		:: 253		/* transfer mailbox records */
T_MAILA		:: 254		/* transfer mail agent records */
T_ANY		:: 255		/* wildcard match */


resolve(domain:string, ty:(1 .. 255)) : set[string] ->
	let res := set<string>()
	in (externC("
			static pthread_once_t init_once = PTHREAD_ONCE_INIT;
			static int init_failed = 0;
			u_char ubuf[65535]; /* large enough for TCP fallback */
		    int responseLen;             /* buffer length */
			ns_msg handle;  /* handle for response message */
			int rrnum;  /* resource record number */
		    ns_rr rr;   /* expanded resource record */

			pthread_once(&init_once, [](){ if (res_init() == -1) init_failed = 1; });
			if (init_failed)
				Cerror(74, _string_(\"DNS res_init\"), 0);
		    
			memset(ubuf, 0, sizeof(ubuf));
			responseLen = res_search(domain, C_IN, ty, ubuf, sizeof(ubuf));
			
			if (responseLen == -1) {
				if (h_errno != HOST_NOT_FOUND && h_errno != NO_DATA)
					Cerror(74, _string_(\"DNS resolution failed\"), 0);
			} else if (ns_initparse(ubuf, responseLen, &handle) < 0) {
				Cerror(74, _string_(\"DNS response parse failed\"), 0);
			} else {
				for(rrnum = 0; rrnum < ns_msg_count(handle, ns_s_an); rrnum++) {
					if (ns_parserr(&handle, ns_s_an, rrnum, &rr) != 0)
						break;
					char buf[2048];
					size_t rdlen = ns_rr_rdlen(rr);
					const u_char *rdata = ns_rr_rdata(rr);
					int rtype = ns_rr_type(rr);
					if(rtype == ns_t_a) {
						if (rdlen == NS_INADDRSZ && inet_ntop(AF_INET, rdata, buf, sizeof(buf)))
							res->addFast(_string_(GC_STRING(copy_string(buf))));
					} else if(rtype == ns_t_aaaa) {
						if (rdlen == NS_IN6ADDRSZ && inet_ntop(AF_INET6, rdata, buf, sizeof(buf)))
							res->addFast(_string_(GC_STRING(copy_string(buf))));
					} else if(rtype == ns_t_loc) {
						if (loc_ntoa(rdata, buf))
							res->addFast(_string_(GC_STRING(copy_string(buf))));
					} else if(rtype == ns_t_mx) {
						if (rdlen > 2 && ns_name_uncompress(ns_msg_base(handle), ns_msg_end(handle), rdata + 2, buf, sizeof(buf)) > 0)
							res->addFast(_string_(GC_STRING(copy_string(buf))));
					} else if(rtype == ns_t_ns || rtype == ns_t_cname || rtype == ns_t_ptr ||
							  rtype == ns_t_mb || rtype == ns_t_md || rtype == ns_t_mf ||
							  rtype == ns_t_mg || rtype == ns_t_mr) {
						if (ns_name_uncompress(ns_msg_base(handle), ns_msg_end(handle), rdata, buf, sizeof(buf)) > 0)
							res->addFast(_string_(GC_STRING(copy_string(buf))));
					}
				}
			}"),
		res)


