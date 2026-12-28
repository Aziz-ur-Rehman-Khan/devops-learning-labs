#!/usr/bin/env bash
# The same policy with classic iptables, for older hosts. Save with: iptables-save > /etc/iptables/rules.v4
set -euo pipefail
ADMIN_NET="${ADMIN_NET:-10.0.0.0/8}"

iptables -F
iptables -X
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT

iptables -A INPUT -i lo -j ACCEPT
iptables -A INPUT -m conntrack --ctstate ESTABLISHED,RELATED -j ACCEPT
iptables -A INPUT -m conntrack --ctstate INVALID -j DROP
iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 5/second -j ACCEPT

# SSH from the admin network, with brute-force protection via the "recent" module
iptables -A INPUT -p tcp --dport 22 -s "$ADMIN_NET" -m conntrack --ctstate NEW -m recent --set --name SSH
iptables -A INPUT -p tcp --dport 22 -s "$ADMIN_NET" -m conntrack --ctstate NEW -m recent --update --seconds 60 --hitcount 5 --name SSH -j DROP
iptables -A INPUT -p tcp --dport 22 -s "$ADMIN_NET" -j ACCEPT

iptables -A INPUT -p tcp -m multiport --dports 80,443 -j ACCEPT
iptables -A INPUT -m limit --limit 10/minute -j LOG --log-prefix "ipt-drop: " --log-level 6

echo "iptables policy applied"
