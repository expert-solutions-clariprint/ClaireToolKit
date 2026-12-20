// Md5 module — legacy MD5 hashing helpers.
// MD5 is kept for compatibility/checksums only and must not be used for
// security-sensitive purposes.

private/HEX_DIGITS :: "0123456789abcdef"

[private/md5_hex(digest:string) : string ->
	let res := ""
	in (for i in (1 .. length(digest))
			(let b := integer!(digest[i])
			in (res :/+ substring(HEX_DIGITS, (b / 16) + 1, (b / 16) + 1),
				res :/+ substring(HEX_DIGITS, (b mod 16) + 1, (b mod 16) + 1))),
		res)]

[md5_digest(self:string) : string ->
	let len := length(self)
	in (externC("unsigned char digest[16]"),
		externC("CLMD5_CTX ctx"),
		externC("MD5Init(&ctx)"),
		externC("MD5Update(&ctx,(unsigned char*)self,len)"),
		externC("MD5Final(digest, &ctx)"),
		copy(externC("(char*)digest", string), 16))]

[md5(self:string) : string -> md5_hex(md5_digest(self))]

[private/md5_file_digest_of(filename:string) : string ->
	if (not(isfile?(filename)))
		error("Md5: file not found: ~A", filename),
	let f := fopen(filename, "rb")
	in (externC("unsigned char digest[16]"),
		externC("CLMD5_CTX ctx"),
		externC("MD5Init(&ctx)"),
		try (
			while (not(eof?(f)))
				(let raw := fread(f, 4096),
					len := length(raw)
				in (if (len > 0)
						externC("MD5Update(&ctx,(unsigned char*)raw,len)"))),
			externC("MD5Final(digest, &ctx)"),
			fclose(f))
		catch any (fclose(f), close(exception!())),
		copy(externC("(char*)digest", string), 16))]

[md5_file_digest(self:string) : string -> md5_file_digest_of(self)]

[md5_file(self:string) : string -> md5_hex(md5_file_digest_of(self))]
