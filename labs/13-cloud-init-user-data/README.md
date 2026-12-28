# Lab 13: VM bootstrap with cloud-init user data

One YAML file that turns a fresh Ubuntu 24.04 VM into a hardened server running the books API behind a web application firewall, on its first boot, with nobody logging in. The Terraform module in lab 12 passes it to EC2 as user data; the same file works on Azure, GCP, DigitalOcean, Hetzner, OpenStack and local Multipass VMs.

## The idea in one minute

Every cloud VM can be given **user data** at launch. On first boot, **cloud-init** reads it and configures the machine: users, SSH keys, packages, files, services. This is the difference between a **pet** server (built by hand, fixed by hand, nobody dares rebuild it) and **cattle** (any instance can be replaced by launching a new one with the same user data).

It pairs with **immutable infrastructure**: instead of patching a running server, change the user data and replace the instance (lab 12 sets `user_data_replace_on_change`).

## What happens on first boot

| Step | Config | Why |
|------|--------|-----|
| Update and install packages | `package_upgrade`, `packages` | The VM starts patched, with only what it needs |
| Key-only admin user, no root, no passwords | `users`, `ssh_pwauth`, `disable_root` | Removes password guessing entirely |
| SSH hardening drop-in | `/etc/ssh/sshd_config.d/10-hardening.conf` | One allowed user, 3 tries, no forwarding; survives package updates |
| fail2ban | `/etc/fail2ban/jail.d/sshd.local` | Bans IPs after 5 failures in 10 minutes |
| Automatic security updates | unattended-upgrades with a 03:30 reboot window | Patches land without anyone remembering |
| Kernel network hardening | `/etc/sysctl.d/90-hardening.conf` | Anti-spoofing, no ICMP redirects, SYN cookies |
| Firewall (lab 15) | `/etc/nftables.conf` | Default deny; SSH from the VPC only |
| Audit logging | `auditd` | Records privileged actions for investigations |
| App and WAF (labs 14 and 16) | Podman Quadlet units | API on a private container network; only the WAF listens on port 80; `podman auto-update` keeps images current |

## Try it

Validate locally (what CI runs):

```bash
./test.sh
# Valid schema /lab/cloud-init.yaml
# nftables syntax ok, sshd config ok, quadlet units generate
```

Boot a real VM locally with [Multipass](https://multipass.run), after replacing the SSH key:

```bash
multipass launch 24.04 --name books --cloud-init cloud-init.yaml
multipass exec books -- cloud-init status --wait     # status: done
multipass exec books -- curl -s localhost/books      # through the WAF
multipass exec books -- curl -s "localhost/books?id=1'%20OR%20'1'='1"   # 403 from the WAF
```

Debug a boot: `/var/log/cloud-init-output.log` and `cloud-init analyze show`.

## Things I learned

- User data runs **once**, on first boot. Changes to a running VM need a new instance (or config management like Ansible), which is the point.
- Files written by `write_files` happen before `runcmd`, so services can be enabled knowing their config already exists.
- User data is readable from inside the VM through the metadata service, so it must never contain secrets; fetch them at boot from a secrets manager instead.
