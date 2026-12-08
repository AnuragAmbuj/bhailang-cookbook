# 09 — DNS stub resolver

Builds an RFC 1035 A-record query by hand, sends it over UDP, parses the
response (including `0xC0` name compression), and prints the IP.

Includes a tiny in-process mock DNS server so the whole flow runs offline:

```bash
./build/09_dns_stub server 5353
./build/09_dns_stub client 127.0.0.1 5353 example.com
```