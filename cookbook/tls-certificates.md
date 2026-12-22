# TLS and certificates

Check, create and convert certificates with openssl.

[All pages](README.md)

## Check a live site

### Expiry, issuer and names

🟩 **Read-only check** · Your machine · bash

```bash
HOST=example.com   # EDIT
openssl s_client -connect "$HOST:443" -servername "$HOST" </dev/null 2>/dev/null | openssl x509 -noout -subject -issuer -dates -ext subjectAltName
```

> Always pass `-servername`. Without it you may be shown a different site's certificate.

### Does the chain verify

🟩 **Read-only check** · Your machine · bash

```bash
HOST=example.com   # EDIT
openssl s_client -connect "$HOST:443" -servername "$HOST" </dev/null 2>/dev/null | grep 'Verify return code'
```

Expect: `Verify return code: 0 (ok)`. Code 21 or 20 usually means the server isn't sending the intermediate certificate.

## Check files

### Read a certificate

🟩 **Read-only check** · Your machine · bash

```bash
openssl x509 -in server.crt -noout -text
```

### Do the key and certificate match

🟩 **Read-only check** · Your machine · bash

```bash
openssl x509 -in server.crt -noout -pubkey | openssl sha256
openssl pkey -in server.key -pubout | openssl sha256
```

Expect: Two identical hashes.

### Does it expire within 30 days

🟩 **Read-only check** · Your machine · bash

```bash
openssl x509 -in server.crt -noout -checkend 2592000
```

Expect: `Certificate will not expire`

## Create

### Make a key and a signing request

🟧 **Change** · Your machine · bash

```bash
openssl req -new -newkey rsa:2048 -nodes -keyout server.key -out server.csr -subj '/CN=www.example.com' -addext 'subjectAltName=DNS:www.example.com,DNS:example.com'
openssl req -in server.csr -noout -text | grep -A1 'Alternative Name'
```

Expect: Both names. Browsers read the alternative names and ignore the CN.

### Make a self-signed certificate for a lab

🟧 **Change** · Your machine · bash

```bash
openssl req -x509 -newkey rsa:2048 -nodes -days 365 -keyout lab.key -out lab.crt -subj '/CN=lab.example.com' -addext 'subjectAltName=DNS:lab.example.com'
```

## Convert

### PEM to PFX, for Windows and IIS

🟧 **Change** · Your machine · bash

```bash
openssl pkcs12 -export -inkey server.key -in server.crt -certfile chain.crt -out server.pfx
```

### PFX to PEM

🟧 **Change** · Your machine · bash

```bash
openssl pkcs12 -in server.pfx -nokeys -out certs.pem
openssl pkcs12 -in server.pfx -nocerts -nodes -out server.key
```

> The second file is an unencrypted private key. Set it to mode 600 and delete it when you're done. An old PFX may need `-legacy` on OpenSSL 3.

---

_Status: draft, 2026-12-22. Run with OpenSSL 3.0 against test certificates and a local server._
