# W1-03: Networking fundamentals & DNS

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-03 exactly as specified in plan/wave-1/W1-03-networking-fundamentals-dns.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-03 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 13 files and 2 folder READMEs |
| Linked by | AWS and Azure networking (W2-05, W2-06, W2-11), Linux and Windows networking (W3-02, W3-06), triage (W5-08). |

## Mission

Write the vendor-neutral networking and DNS concepts that every cloud networking doc, OS networking doc and triage tree links to. Cloud specifics appear only as short comparisons; depth lives in the cloud folders.

## Boundaries

Routing, BGP, VPN, load balancing, HTTP, firewalls and the troubleshooting method are W1-04, which also owns `networking/README.md`. Route 53, Azure DNS and hybrid resolvers are wave 2; resolver configuration on Linux and Windows is wave 3.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### networking/fundamentals/

#### `networking/fundamentals/osi-and-tcpip.md` (guide)

Layers as a troubleshooting tool.

Must cover:

- where SGs, NACLs, ALBs and NLBs sit

#### `networking/fundamentals/ipv4-subnetting.md` (guide)

CIDR math ; RFC 1918 ; CGNAT 100.64.0.0/10 ; link-local 169.254.0.0/16 (metadata services) ; summarization ; reserved IPs per subnet by cloud.

#### `networking/fundamentals/subnet-cheatsheet.md` (reference)

/8 to /32 with masks, host counts and usable counts per cloud.

#### `networking/fundamentals/ipv6-essentials.md` (guide)

GUA, ULA, link-local ; SLAAC vs DHCPv6 ; /64 subnets ; never block ICMPv6 wholesale.

#### `networking/fundamentals/tcp-and-udp.md` (guide)

Handshake and states (TIME_WAIT, CLOSE_WAIT) ; window scaling ; MTU/MSS and PMTUD black holes ; keepalives vs idle timeouts on LBs and NATs.

#### `networking/fundamentals/ports-reference.md` (reference)

Common service ports including AD (88, 135, 389, 445, 464, 636, 3268, dynamic RPC 49152-65535).

#### `networking/fundamentals/nat.md` (guide)

SNAT vs DNAT ; port exhaustion ; hairpin NAT ; NAT traversal.

### networking/dns/

#### `networking/dns/how-resolution-works.md` (guide)

Stub, recursive, root, TLD, authoritative ; caching layers ; negative caching via SOA.

#### `networking/dns/record-types.md` (reference)

A, AAAA, CNAME (no apex), ALIAS, MX, TXT, SRV, CAA, NS, SOA, PTR.

#### `networking/dns/ttl-and-changes.md` (guide)

Propagation is caching ; lower TTL at least one old-TTL ahead ; registrar NS TTLs.

#### `networking/dns/split-horizon-and-forwarding.md` (guide)

Internal vs external answers ; conditional forwarding ; hybrid resolver patterns.

#### `networking/dns/email-records.md` (guide)

SPF (10-lookup limit), DKIM, DMARC rollout from none to reject, MTA-STS.

#### `networking/dns/dns-troubleshooting.md` (guide)

dig, nslookup, Resolve-DnsName.

Must cover:

- +trace
- querying a specific server
- authoritative vs cached
- CNAME chains

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `networking/fundamentals/README.md`
- `networking/dns/README.md`

## Accuracy traps

1. Reserved addresses per subnet differ by cloud (AWS 5, Azure 5, GCP 4), and so do minimum subnet sizes (AWS /28, Azure /29, GCP /29). Verify all six; the subnet cheat sheet needs a usable-hosts column per cloud.
2. 169.254.0.0/16 is link-local, which is why cloud metadata, DNS and time endpoints live there (169.254.169.254; AWS's 169.254.169.253 and 169.254.169.123). Azure's 168.63.129.16 is the exception: a public-range virtual IP. Explain why none of them are reachable from outside the host.
3. The AD port list must be complete: 53, 88, 123, 135, 389 (TCP and UDP), 445, 464, 636, 3268, 3269, 9389 and dynamic RPC 49152-65535.
4. Negative answers are cached too, for a time taken from the SOA record (RFC 2308): the classic 'I fixed the record but it still fails' cause.
5. A CNAME can't share a name with any other record, so it can't sit at the zone apex. ALIAS and CNAME flattening are provider features, not DNS standards.
6. SPF's 10-lookup limit counts include, a, mx, ptr, exists and redirect, but not ip4 or ip6. Going over returns permerror, so SPF can't pass and DMARC can't use it.
7. A pile of CLOSE_WAIT sockets is an application bug (it never closes them); TIME_WAIT is normal. NAT gateways, firewalls and load balancers silently drop idle connections after their timeout; tie this to keepalive settings.

## Validation

- Run every command example (dig, nslookup, Resolve-DnsName, ss) and show realistic output with placeholder addresses.
- Recheck every calculation in the subnet cheat sheet (for example with Python's `ipaddress` module).

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-03`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-03: Networking fundamentals & DNS` is open with the package report as its description.
