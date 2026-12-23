# Network troubleshooting

Work up from the bottom: address, route, name, port, application.

[All pages](README.md)

## Address and route

### Your addresses, routes and the path to one host

🟩 **Read-only check** · Your machine · bash

```bash
ip -br addr
ip route
ip route get 1.1.1.1
```

> On macOS use `ifconfig` and `netstat -rn`. On Windows see [Windows networking](windows-networking.md).

### Can you reach it, and where does it stop

🟩 **Read-only check** · Your machine · bash

```bash
ping -c 4 example.com
mtr -rwc 20 example.com
```

> A failed ping proves little, because many networks block ICMP. Test the port instead.

## DNS

### Look up a name

🟩 **Read-only check** · Your machine · bash

```bash
dig +short example.com
dig example.com MX +short
```

### Ask a specific server, to compare answers

🟩 **Read-only check** · Your machine · bash

```bash
dig @1.1.1.1 example.com +short
dig @8.8.8.8 example.com +short
```

> Different answers mean caching, or separate internal and external zones.

### Follow it from the root, skipping caches

🟩 **Read-only check** · Your machine · bash

```bash
dig +trace example.com
```

### See what the operating system will use

🟩 **Read-only check** · Your machine · bash

```bash
getent hosts example.com
resolvectl status
```

> `dig` ignores `/etc/hosts` and `getent` doesn't. If they disagree, check that file.

## Port

### Is the port open

🟩 **Read-only check** · Your machine · bash

```bash
nc -zv -w 5 example.com 443
```

Expect: `succeeded!` or `open`. A timeout means a firewall or a bad route. "Refused" means the host answered and nothing is listening.

### Without nc installed

🟩 **Read-only check** · Your machine · bash

```bash
timeout 5 bash -c '</dev/tcp/example.com/443' && echo open || echo closed
```

## HTTP

### Status and headers

🟩 **Read-only check** · Your machine · bash

```bash
curl -sSI https://example.com
```

### Where the time goes

🟩 **Read-only check** · Your machine · bash

```bash
curl -s -o /dev/null -w 'dns %{time_namelookup}\nconnect %{time_connect}\ntls %{time_appconnect}\nfirst byte %{time_starttransfer}\ntotal %{time_total}\nstatus %{http_code}\n' https://example.com
```

> The times are cumulative. A large jump from `tls` to `first byte` is a slow server, not a slow network.

### Test a new server before you change DNS

🟩 **Read-only check** · Your machine · bash

```bash
curl -sSI --resolve www.example.com:443:203.0.113.10 https://www.example.com
```

### What public IP do I have

🟩 **Read-only check** · Your machine · bash

```bash
curl -s https://checkip.amazonaws.com
```

## Packets

### Capture traffic for one host and port

🟩 **Read-only check** · Your machine · bash

```bash
sudo tcpdump -ni any -c 50 host 203.0.113.10 and port 443
```

### Save a capture for Wireshark

🟩 **Read-only check** · Your machine · bash

```bash
sudo tcpdump -ni any -w /tmp/capture.pcap port 53
```

> SYN going out with nothing coming back: something is dropping it. SYN answered by RST: the port is closed.

### Find an MTU problem

🟩 **Read-only check** · Your machine · bash

```bash
ping -c 3 -M do -s 1472 example.com
```

> 1472 plus 28 bytes of headers is 1500. If this fails and `-s 1300` works, something in the path has a smaller MTU, usually a VPN.

---

_Status: draft, 2026-12-22. Syntax-checked; DNS, HTTP and port checks partly run on Ubuntu 24.04._
