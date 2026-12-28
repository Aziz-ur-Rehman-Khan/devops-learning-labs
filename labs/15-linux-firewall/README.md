# Lab 15: Linux firewall with nftables and iptables

A default-deny host firewall for a web server, written for nftables (the modern Linux firewall) and for classic iptables, with a test that proves it works by probing a real container from another one.

## The idea in one minute

A host firewall decides which network packets reach your programs. The safe design is **default deny**: drop everything, then allow only what the server is for. Three ideas do most of the work:

- **Connection tracking (conntrack):** once you allow a connection, its replies are allowed automatically (`ct state established,related`).
- **Allow-lists by port and source:** web ports from anywhere, SSH only from the admin network.
- **Rate limits:** slow down brute-force attempts and stop logs from flooding.

**nftables** replaced iptables as the kernel's firewall framework (Debian 10+, Ubuntu 20.04+, RHEL 8+). It has one tool, one syntax for IPv4 and IPv6, sets and atomic rule loading. iptables still appears on older systems and in many guides, so both are here.

## What's in here

| File | What it shows |
|------|---------------|
| `nftables.conf` | `inet` table for IPv4 and IPv6, default-drop input and forward, conntrack, ICMP essentials, SSH from admin networks only, a dynamic set that blocks SSH abusers for 10 minutes, web ports open, rate-limited drop logging |
| `iptables.sh` | The same policy with iptables, using the `conntrack`, `recent`, `multiport` and `limit` modules |
| `test.sh` | Two containers on a private network: proves port 9000 is reachable, loads the ruleset, then proves port 80 still works and port 9000 is blocked |

## Try it

```bash
./test.sh
# PASS port 9000 is reachable before the firewall (so the test is meaningful)
# PASS port 80 is open
# PASS port 9000 is blocked by default-deny
```

On a server (keep a second session open in case you lock yourself out):

```bash
sudo nft -c -f nftables.conf          # check only
sudo cp nftables.conf /etc/nftables.conf
sudo systemctl enable --now nftables  # persists across reboots
sudo nft list ruleset
sudo nft list set inet filter ssh_abusers
journalctl -k -g nft-drop             # sampled drops
```

## Things I learned

- On cloud VMs the firewall is layered: security groups (lab 12) at the network edge, nftables on the host. Each catches what the other misses, for example a process accidentally listening on 0.0.0.0.
- Docker writes its own iptables rules and published ports bypass the host's INPUT chain; restrict container exposure with `127.0.0.1:` port bindings (lab 01) or the `DOCKER-USER` chain.
- A test that only checks "allowed port works" proves nothing; the test first shows the blocked port **was** reachable.
