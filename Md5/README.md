# Md5

`Md5` provides MD5 hashing functions for strings and files.

> **Security warning**: MD5 is cryptographically broken and must not be used
> for passwords, signatures, or the integrity of sensitive data. The module is
> retained for compatibility and checksums.

## API

```claire
Md5/md5(s:string) : string            // hexadecimal digest (32 characters)
Md5/md5_digest(s:string) : string     // raw digest (16 bytes)
Md5/md5_file(filename:string) : string
Md5/md5_file_digest(filename:string) : string
```

The `md5_file` and `md5_file_digest` functions read files in 4096-byte blocks
and always close the descriptor, including when an error occurs. A missing file
raises an explicit error.

## Examples

```claire
(use_module("Md5"))

(printf("~A\n", Md5/md5("abc")))
// 900150983cd24fb0d6963f7d28e17f72
```

## Build and Tests

From the module directory:

```sh
claire -os 3 -cm
./Darwin-arm-g++21.0.0/Md5 -f tests/test.cl -q
```

The tests verify RFC 1321 vectors, file hashing (fixture and multi-block file),
and error cases.

## License

Licensed under **Apache License 2.0**. See `LICENSE`.
