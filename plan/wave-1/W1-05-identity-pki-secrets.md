# W1-05: Identity, PKI & secrets

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-05 exactly as specified in plan/wave-1/W1-05-identity-pki-secrets.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-05 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 18 files and 6 folder READMEs |
| Linked by | AWS IAM and Identity Center (W1-06, W2-02, W2-03), Entra ID (W1-07, W2-10), Active Directory (W3-04), incident response (W5-02), triage. |

## Mission

Write the vendor-neutral identity protocols, certificate and TLS knowledge, and secrets-management principles that cloud identity docs, Active Directory docs and incident playbooks link to.

## Boundaries

AWS IAM is W1-06 and W2-02; Entra ID is W1-07 and W2-10; AD CS operations are W3-04. Frameworks, threat modeling, detection and incident response are wave 5. You own `security/README.md`.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### security/identity-and-access/

#### `security/identity-and-access/principles.md` (guide)

Least privilege, separation of duties, just-in-time access, need-to-know in cloud terms.

#### `security/identity-and-access/saml.md` (guide)

SP vs IdP initiated ; signed assertions ; certificate rollover ; clock skew and audience errors.

#### `security/identity-and-access/oauth2-and-oidc.md` (guide)

Auth code + PKCE, client credentials, device code ; ID vs access tokens ; JWT validation (iss, aud, exp, JWKS signature).

#### `security/identity-and-access/scim.md` (guide)

Provisioning lifecycle ; deprovisioning as a security control.

#### `security/identity-and-access/kerberos-and-ldap.md` (guide)

Tickets, KDC, SPNs, 5-minute skew, keytabs ; LDAP binds, LDAPS vs StartTLS, signing and channel binding.

#### `security/identity-and-access/mfa-strength.md` (guide)

SMS weakest ; push fatigue and number matching ; TOTP ; FIDO2/passkeys as phishing-resistant.

#### `security/identity-and-access/privileged-access.md` (guide)

Vaulting ; session recording ; break-glass design ; JIT elevation.

#### `security/identity-and-access/non-human-identities.md` (guide)

Inventory ; an owner per identity ; federation over keys ; rotation ; unused detection.

### security/pki-and-certificates/

#### `security/pki-and-certificates/pki-concepts.md` (guide)

Chains and intermediates ; trust stores ; CRL vs OCSP (verify OCSP deprecation by public CAs) ; key usage and EKU ; SANs, not CN.

#### `security/pki-and-certificates/tls-handshake.md` (guide)

TLS 1.2 vs 1.3 ; SNI ; ALPN ; cipher suites ; where termination happens.

#### `security/pki-and-certificates/openssl-cookbook.md` (reference)

Key and CSR with SANs ; inspect ; verify chain ; s_client with -servername ; PEM/DER/PFX conversion ; key-matches-cert check.

#### `security/pki-and-certificates/certificate-lifecycle.md` (guide)

Inventory ; expiry monitoring ; ACME and cloud-managed certs ; max validity shrinking toward 47 days (verify CA/B Forum dates), so automation is mandatory.

#### `security/pki-and-certificates/internal-ca-options.md` (guide)

AD CS ; AWS Private CA ; step-ca and Vault/OpenBao PKI ; distributing root trust.

### security/pki-and-certificates/runbooks/

#### `security/pki-and-certificates/runbooks/replace-expiring-certificate.md` (runbook)

Find every place it lives (LBs, CDNs, servers, appliances, pinned clients) ; chain order ; reloads ; external verification.

### security/pki-and-certificates/troubleshooting/

#### `security/pki-and-certificates/troubleshooting/tls-errors.md` (troubleshooting)

Unknown CA or incomplete chain ; name mismatch ; expired ; protocol mismatch ; missing SNI ; clock skew.

### security/secrets-management/

#### `security/secrets-management/principles.md` (guide)

Never in git, images or user data ; short-lived over long-lived ; central store ; audit ; rotation.

#### `security/secrets-management/tooling-options.md` (guide)

Cloud secret stores, Vault/OpenBao (verify), SOPS with KMS, External Secrets Operator.

#### `security/secrets-management/leaked-secret-response.md` (runbook)

Rotate first, then scrub history (history rewrite is not containment) ; check usage logs ; push protection and pre-commit scanning.

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `security/README.md`: Vendor-neutral security: principles, identity protocols, PKI, detection and response
- `security/identity-and-access/README.md`
- `security/pki-and-certificates/README.md`
- `security/pki-and-certificates/runbooks/README.md`
- `security/pki-and-certificates/troubleshooting/README.md`
- `security/secrets-management/README.md`

## Accuracy traps

1. An ID token tells the client who signed in; an access token is for calling APIs. Never use an ID token as an API credential. Follow the current OAuth security best practice (RFC 9700, verify): no implicit or password grants, PKCE for every public client.
2. JWT validation: verify the signature against the issuer's JWKS (handling key rotation), pin the expected algorithm (never accept `none` or let the token choose), and check iss, aud, exp and nbf.
3. Most SAML failures are clock skew, an audience or entity ID mismatch, a wrong ACS URL or a certificate rollover. Show how to capture and read a SAML response.
4. Kerberos: 5-minute default clock skew; an SPN on the wrong account produces KRB_AP_ERR_MODIFIED; duplicate SPNs break Kerberos and often fall back silently to NTLM. LDAP signing and channel-binding defaults have been tightening (verify per Windows Server version).
5. MFA strength follows the current revision of NIST SP 800-63B (verify): phishing-resistant means FIDO2/WebAuthn or PIV; SMS is the weakest option; push approval needs number matching.
6. Browsers ignore a certificate's CN, so SANs are mandatory. Public TLS lifetimes are shrinking on a CA/Browser Forum schedule that ends at 47 days (verify the current step and dates), so the lifecycle doc must push automation. Some public CAs have retired OCSP (verify, for example Let's Encrypt); present revocation accordingly.
7. `openssl s_client` needs `-servername`, or you may test the default certificate instead of the one for your hostname. Include the check that a private key matches a certificate.
8. Leaked secrets: rotate first. Rewriting git history is cleanup, not containment.

## Validation

- Run every openssl and curl example against a lab CA and test certificates (self-signed is fine).
- Decode a sample JWT and SAML response using placeholder values only.

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-05`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-05: Identity, PKI & secrets` is open with the package report as its description.
