# W1-04: Routing, VPN, HTTP & network troubleshooting

**Kickoff prompt**

```text
Read CLAUDE.md, then complete work package W1-04 exactly as specified in plan/wave-1/W1-04-routing-vpn-http-troubleshooting.md. Use OUTLINE.md for the paths of files you link to. Work on branch wp/W1-04 and finish with the package report.
```

| | |
|---|---|
| Wave | 1: Foundations |
| Depends on | nothing |
| Size | 19 files and 6 folder READMEs |
| Linked by | AWS connectivity and load balancing (W2-06), Azure networking (W2-11), multi-cloud VPN runbooks (W5-07), triage (W5-08). |

## Mission

Write the vendor-neutral routing, BGP, IPsec, SD-WAN, load balancing, HTTP, firewall and packet-analysis references, plus the troubleshooting method that cloud connectivity docs and triage trees build on.

## Boundaries

Addressing, ports, TCP/UDP, NAT and DNS are W1-03. Cloud VPN, Direct Connect, ExpressRoute and cloud load balancers are wave 2. You own `networking/README.md`, which indexes W1-03's folders too.

## Files to create

Create exactly these paths. The type picks the section skeleton in `CLAUDE.md`.

### networking/routing/

#### `networking/routing/routing-fundamentals.md` (guide)

Longest prefix match ; distance and metrics ; static vs dynamic ; blackholes.

#### `networking/routing/bgp-for-cloud-engineers.md` (guide)

eBGP vs iBGP ; private ASNs ; path selection ; prepending and local preference ; MED ; communities ; prefix limits on cloud VPN/DX/ER.

#### `networking/routing/ecmp.md` (guide)

Flow hashing ; VPN ECMP ; asymmetry with stateful devices.

### networking/vpn/

#### `networking/vpn/ipsec.md` (guide)

IKEv1 vs IKEv2 ; phase 1 vs phase 2 ; proposals and DH groups ; PFS ; DPD ; NAT-T on UDP 4500 ; route-based vs policy-based selectors.

#### `networking/vpn/vpn-troubleshooting.md` (troubleshooting)

Phase 1 fails ; phase 2 fails ; up but no traffic ; flapping and rekey collisions.

#### `networking/vpn/remote-access-and-wireguard.md` (guide)

IKEv2, SSL VPN, WireGuard (AllowedIPs as routing) ; split vs full tunnel ; ZTNA alternatives.

### networking/

#### `networking/sd-wan.md` (guide)

Overlay vs underlay ; orchestrators ; app-aware routing ; local breakout ; cloud on-ramps (TGW Connect, Azure vWAN NVAs, GCP NCC) ; SASE relationship.

#### `networking/load-balancing.md` (guide)

L4 vs L7 ; algorithms ; health checks ; persistence ; draining ; TLS termination vs passthrough ; X-Forwarded-For and PROXY protocol.

### networking/http/

#### `networking/http/http-for-operators.md` (guide)

Methods ; status codes and who generated them ; headers that matter ; HTTP/2 and HTTP/3 ; keep-alive.

#### `networking/http/curl-cookbook.md` (reference)

-v and --trace-ascii ; timing breakdown with -w ; --resolve to test before DNS cutover ; mTLS ; redirects.

#### `networking/http/cors-and-caching.md` (guide)

Preflight and credentials ; CORS is a browser rule ; Cache-Control, ETag, CDN cache keys and purges.

### networking/

#### `networking/firewalls-and-proxies.md` (guide)

Stateless vs stateful ; NGFW features ; zones and default deny ; rule review ; forward vs reverse proxies ; TLS interception implications ; FQDN egress filtering.

### networking/packet-analysis/

#### `networking/packet-analysis/tcpdump-and-wireshark.md` (guide)

BPF capture filters ; display filters for TCP problems, TLS, DNS ; follow stream ; expert info.

#### `networking/packet-analysis/reading-a-capture.md` (guide)

Resets vs timeouts ; retransmissions ; zero windows ; TLS alerts ; MSS in SYN packets.

### networking/troubleshooting/

#### `networking/troubleshooting/layered-method.md` (guide)

Bottom-up vs top-down vs divide and conquer ; evidence to collect at each layer.

#### `networking/troubleshooting/mtu-problems.md` (troubleshooting)

Small requests work, large ones hang ; DF ping sizing ; MSS clamping ; tunnel overhead math.

#### `networking/troubleshooting/asymmetric-routing.md` (troubleshooting)

Why stateful devices drop it ; multi-NIC hosts ; detection.

#### `networking/troubleshooting/throughput-and-latency.md` (troubleshooting)

Bandwidth-delay product ; iperf3 ; window limits ; per-flow cloud limits (verify).

#### `networking/troubleshooting/tools-reference.md` (reference)

ping, traceroute, mtr, nc, nmap (authorized use only), ss, iperf3, openssl s_client and what each proves.

### Folder READMEs

Each uses the index skeleton plus a Contents table of everything in its folder, including files other packages own.

- `networking/README.md`: Vendor-neutral networking: the concepts every cloud construct is built on
- `networking/routing/README.md`
- `networking/vpn/README.md`
- `networking/http/README.md`
- `networking/packet-analysis/README.md`
- `networking/troubleshooting/README.md`

## Accuracy traps

1. BGP path selection: give the vendor-neutral order (local preference, AS-path length, origin, MED, eBGP over iBGP, IGP cost, then tie-breakers) and flag Cisco's weight as vendor-specific. Show how prepending and MED steer traffic between a private circuit and a VPN backup, and link each cloud's own route-preference rules rather than restating them.
2. Cloud BGP over IPsec peers on link-local /30s inside the tunnels: AWS uses 169.254.0.0/16 with some blocks reserved, Azure uses the APIPA range 169.254.21.0-169.254.22.255. Verify both.
3. IPsec: explain route-based vs policy-based VPNs and why mismatched traffic selectors take phase 2 down while phase 1 stays up. NAT-T moves ESP into UDP 4500.
4. MTU: show the overhead math for IPsec, GRE and VXLAN instead of one magic number, and cite each cloud's documented tunnel MTU and MSS (verify). PMTUD fails when ICMP 'fragmentation needed' or ICMPv6 'packet too big' is blocked.
5. Load balancers: the core skill is telling who generated a 5xx, the load balancer or the target. For X-Forwarded-For, trust only entries added by proxies you control (read from the right). Cover PROXY protocol v1 and v2.
6. curl: the `-w` timing variables (`time_namelookup`, `time_connect`, `time_appconnect`, `time_starttransfer`, `time_total`) and `--resolve` for testing a new endpoint before a DNS cutover.
7. Describe nmap and similar tools for authorized use on your own infrastructure only; no exploitation content.

## Validation

- Run every command example against lab hosts and show realistic output with placeholder addresses.
- Check the BGP and IPsec parameter tables against at least two vendors' documentation.

## Definition of done

- Every file above exists at its exact path, and nothing else was added.
- Markdown files have complete front matter with `status: draft` and `owner: W1-04`; every section of the type's skeleton is filled and every must-cover item is addressed.
- Every code file passed its validator, or the failure is listed in the package report.
- Every number, limit and date has a source, and every `(verify)` item was checked against current documentation.
- Links to other packages' files are relative paths from `OUTLINE.md`, even where those files don't exist yet.
- PR `W1-04: Routing, VPN, HTTP & network troubleshooting` is open with the package report as its description.
