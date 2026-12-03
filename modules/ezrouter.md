# ezrouter

A simple NixOS module for router setup with VLANs, DHCPv4/DHCPv6, DNS, and firewall using `systemd-networkd` + `nftables`.

## ✨ Features

- Bridge + VLAN interfaces via `systemd-networkd`
- DHCPv4 server & DHCPv6 Prefix Delegation
- DNS via `systemd-resolved`
- Optional inter-VLAN isolation with `nftables`
- NAT for internal interfaces
- Port opening on any interface(s) with optional per-source-IP rate limiting
- Port forwarding to internal hosts
- Flow offload for slow hardware (optional)
- DNS names for DHCP clients, from the name they send (optional)
- Native Firewall rules are used.
- **Smart defaults**: VLAN `address` and `subnetId` auto-derived from VLAN ID (only `id` is required)

## 🚀 Quick Start

```nix
{
  services.ezrouter = {
    # activate service
    enable = true;
    
    # external interface
    wan.device = "eth0";
    
    # internal interfaces
    bridge.devices = [ "eth1" ];

    # optional vlans (add one row per vlan)
    vlan.guests.id = 10;
  };
}
```

## ⚙️ All Options

### Global Settings

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `services.ezrouter.enable` | bool | `false` | Enable the ezrouter module |
| `services.ezrouter.debug` | bool | `false` | Enable debug logging (`SYSTEMD_LOG_LEVEL=debug`) for `systemd-networkd` |
| `services.ezrouter.flowOffload` | bool | `false` | Forward accepted connections on a shortcut past the routing and firewall path, for when the router's CPU limits the speed. See [Firewall & NAT Behavior](#-firewall--nat-behavior) |
| `services.ezrouter.isolateVlans` | bool | `true` | Block traffic between VLANs (inter-VLAN isolation) |
| `services.ezrouter.vlanFirewallPorts.allowedTCPPorts` | list of port | `[]` | TCP ports on the router itself that clients on every VLAN may connect to. Does not affect routed traffic. |
| `services.ezrouter.vlanFirewallPorts.allowedUDPPorts` | list of port | `[]` | UDP ports on the router itself that clients on every VLAN may reach, on top of DNS and DHCP. Does not affect routed traffic. |
| `services.ezrouter.trustedInterfaces` | list of str | `[bridge.name]` | Interfaces with no firewall restrictions |
| `services.ezrouter.domain` | null or str | `networking.domain` | Domain sent to DHCP clients (option 15), so a short name like `nas` finds `nas.lan`; `null` sends none |
| `services.ezrouter.internalInterfaces` | list of str | *auto* | Internal interfaces for NAT/masquerading (default: bridge + all VLANs) |
| `services.ezrouter.openPorts` | list of submodule | `[]` | Ports to open on specific interfaces. See [Open Ports](#-open-ports) below. |

### WAN Settings (`services.ezrouter.wan`)

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `wan.device` | str | *required* | WAN interface name (e.g., `"eth0"`) |
| `wan.ipv6PrivacyExtensions` | str | `"no"` | Enable IPv6 privacy extensions (`"no"`, `"yes"`, `"kernel"`) |
| `wan.prefixHint` | int | `56` | DHCPv6 prefix delegation hint (e.g., `56` for `/56`, `64` for `/64`) |
| `wan.keepConfiguration` | enum or null | `null` | Controls whether addresses and routes are removed when networkd stops or starts. `"static"`: static addresses/routes are not removed on startup. `"dynamic-on-stop"`: dynamic addresses/routes (DHCP, SLAAC) are not removed on stop. `"dynamic"`: dynamic addresses/routes are never removed, even on lease expiry. `"yes"`: implies both `"static"` and `"dynamic"`. |
| `wan.sendRelease` | bool | `false` | When `false`, the DHCPv6 client does not send a Release message when the interface goes down or networkd stops. Keeps the IPv6 prefix stable across reboots; most ISPs reassign the same lease regardless. |
| `wan.useMACAsIdentity` | bool | `false` | Use the interface MAC address as DHCPv4 client identifier and DHCPv6 DUID. Useful for ISPs that bind leases to MAC address. |
| `wan.masqueradeOnly` | bool | `true` | Only masquerade traffic leaving through the WAN interface. See [Firewall & NAT Behavior](#-firewall--nat-behavior) below. |
| `wan.forwardPorts` | list of submodule | `[]` | Port forwarding rules from WAN to internal hosts. See [Port Forwarding](#-port-forwarding) below. |
| `wan.openPorts` | list of submodule | `[]` | Ports to open on the WAN interface. Shorthand for `openPorts` entries with `interfaces` set to `wan.device`. See [Open Ports](#-open-ports) below. |

### Bridge Settings (`services.ezrouter.bridge`)

By default every port in `bridge.devices` carries every VLAN, so a trunk to a switch or access point just works. That also means anything plugged in can tag its way into any VLAN. With `bridge.vlanFiltering = true` the bridge filters VLANs: each port carries only the VLANs listed for it in `bridge.ports`, and ports in `devices` are on the LAN only. Reboot after the first switch to it, as a bridge that is already up may be left without the LAN until then.

```nix
bridge.vlanFiltering = true;
bridge.devices = [ "enp2s0" ];                  # LAN only
bridge.ports.enp3s0.untagged = "iot";           # plug anything in: it is on iot
bridge.ports.enp4s0.tagged = [ "iot" "guest" ]; # trunk to an access point, LAN untagged
bridge.ports.enp5s0.tagged = [ 4 ];             # VLAN 4 is carried through to another router, none here
```

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `bridge.name` | str | `"lan"` | Name of the bridge interface |
| `bridge.devices` | list of str | `[]` | Physical interfaces to attach to bridge. They carry every VLAN, or with `vlanFiltering` the LAN only |
| `bridge.vlanFiltering` | bool | `false` | Let each port carry only the VLANs given for it in `bridge.ports` |
| `bridge.ports.<dev>.untagged` | str, int or null | `null` | With `vlanFiltering`: the VLAN (name from `vlan`, or a bare ID) that whatever is plugged into this port lands on. `null` is the LAN |
| `bridge.ports.<dev>.tagged` | list of str or int | `[]` | With `vlanFiltering`: the VLANs this port also carries tagged, e.g. towards an access point or switch: names from `vlan`, or bare IDs for a VLAN this router only carries across the bridge (another router is on it) |
| `bridge.vlanId` | int | `1` | With `vlanFiltering`: the VLAN ID the bridge uses internally for the untagged LAN. Change it only if it clashes with a VLAN ID |
| `bridge.address` | str | `"192.168.1.1"` | IPv4 address for the bridge |
| `bridge.netmask` | str | `"24"` | Netmask/CIDR for bridge address |
| `bridge.subnetId` | int | `1` | Subnet ID for DHCPv6 prefix delegation |
| `bridge.ipv6PrivacyExtensions` | str | `"no"` | Enable IPv6 privacy extensions |
| `bridge.enableDHCPv4` | bool | `true` | Enable DHCPv4 server on bridge |
| `bridge.enableDHCPv6` | bool | `true` | Enable DHCPv6 Prefix Delegation on bridge |
| `bridge.enableDNS` | bool | `true` | Advertise router as DNS server via DHCP on bridge |
| `bridge.forceLocalDNS` | bool | `false` | Send DNS from bridge clients that use another server to the router anyway, see [DNS Configuration](#-dns-configuration) |
| `bridge.enableMDNS` | bool | `false` | Answer mDNS (`hostname.local`) and advertise `/etc/systemd/dnssd/*.dnssd` services on the bridge, see [mDNS](#-mdns) |
| `bridge.leaseNames` | bool | `false` | Make DHCP clients on the bridge resolvable by the name they send, as `name.<domain>`, see [DHCP Client Names](#-dhcp-client-names) |
| `bridge.staticLeases` | list of submodule | `[]` | Clients that always get the same DHCPv4 address. See [Static Leases](#-static-leases) below. |
| `bridge.dhcpOptions` | list of str | `[]` | Further DHCPv4 options to send, each as `number:type:value` (systemd-networkd's `SendOption=`), e.g. `"44:ipv4address:192.168.1.1"` for a WINS server |

### VLAN Settings (`services.ezrouter.vlan.<name>`)

> 💡 **Smart Defaults**: Only `id` is required. All other fields are optional and auto-derived from the VLAN ID.

| Option | Type | Default | Description |
|--------|------|---------|-------------|
| `vlan.<name>.id` | int | *required* | VLAN ID (1–4094). Used to derive `address` and `subnetId` if not specified. |
| `vlan.<name>.address` | str | `"192.168.<id>.1"` | IPv4 address for the VLAN interface. Auto-derived from `id` if omitted (e.g., `id=30` → `192.168.30.1`). |
| `vlan.<name>.netmask` | str | `"24"` | Netmask/CIDR for VLAN address. |
| `vlan.<name>.subnetId` | int | `<id>` | Subnet ID for DHCPv6 prefix delegation. Defaults to match `id` if omitted. |
| `vlan.<name>.ipv6PrivacyExtensions` | str | `"no"` | Enable IPv6 privacy extensions. |
| `vlan.<name>.enableDHCPv4` | bool | `true` | Enable DHCPv4 server on this VLAN. |
| `vlan.<name>.enableDHCPv6` | bool | `true` | Enable DHCPv6 Prefix Delegation + RA on this VLAN. |
| `vlan.<name>.enableDNS` | bool | `true` | Advertise router as DNS server via DHCP on this VLAN. |
| `vlan.<name>.forceLocalDNS` | bool | `false` | Send DNS from clients on this VLAN that use another server to the router anyway, see [DNS Configuration](#-dns-configuration). |
| `vlan.<name>.enableMDNS` | bool | `false` | Answer mDNS and advertise `.dnssd` services on this VLAN, see [mDNS](#-mdns). |
| `vlan.<name>.leaseNames` | bool | `false` | The same for DHCP clients on this VLAN, as `name.<vlan>.<domain>` (e.g. `printer.iot.lan`). |
| `vlan.<name>.staticLeases` | list of submodule | `[]` | Clients that always get the same DHCPv4 address on this VLAN. See [Static Leases](#-static-leases) below. |
| `vlan.<name>.dhcpOptions` | list of str | `[]` | Further DHCPv4 options to send on this VLAN, as for the bridge |
| `vlan.<name>.allowedTCPPorts` | list of port | `[]` | TCP ports on the router itself that clients on this VLAN may connect to. Added to `vlanFirewallPorts.allowedTCPPorts`. Does not affect routed traffic. |
| `vlan.<name>.allowedUDPPorts` | list of port | `[]` | UDP ports on the router itself that clients on this VLAN may reach. Added to `vlanFirewallPorts.allowedUDPPorts`. Does not affect routed traffic. |

#### VLAN Example Patterns

```nix
# Minimal: ONLY specify VLAN ID
vlan.iot = { id = 30; };
# → address="192.168.30.1", subnetId=30, all services enabled

# Override specific defaults
vlan.cameras = {
  id = 50;
  address = "172.16.50.1";  # custom private subnet
  netmask = "23";            # larger subnet
};

# Disable services for a VLAN
vlan.dmz = {
  id = 99;
  enableDHCPv4 = false;
  enableDHCPv6 = false;
  enableDNS = false;
};

# Open specific ports on one VLAN only
vlan.tap = {
  id = 20;
  allowedTCPPorts = [ 139 445 1081 1082 ];  # SMB + proxy ports
};
```

## 📌 Static Leases

Gives a client the same IPv4 address every time, based on its MAC address. Each entry in `bridge.staticLeases` or `vlan.<name>.staticLeases` supports:

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `mac` | str | *required* | MAC address of the client |
| `address` | str | *required* | IPv4 address it always gets (inside that interface's network) |
| `name` | str or null | `null` | Host name the router's DNS answers with this address |

```nix
bridge.staticLeases = [
  { mac = "aa:bb:cc:dd:ee:01"; address = "192.168.1.50"; }
  { mac = "aa:bb:cc:dd:ee:02"; address = "192.168.1.51"; name = "printer.lan"; }
];

vlan.iot.staticLeases = [
  { mac = "aa:bb:cc:dd:ee:03"; address = "192.168.30.20"; name = "camera.lan"; }
];
```

A client picks up its fixed address the next time it renews its lease; reconnect it to force that. Names are served from the router's hosts file, so they resolve for every client that uses the router as DNS server.

## 🏷️ DHCP Client Names

With `leaseNames = true` on the bridge or a VLAN, every client that gets a DHCPv4 lease there resolves through the router's DNS server by the name it sends with its request: as `name.<domain>` on the bridge (`domain` must be set, e.g. `lan`), and as `name.<vlan>.<domain>` on a VLAN (e.g. `printer.iot.lan`). It uses systemd-networkd's `LocalLeaseDomain=` (systemd 259 or newer); nothing else is installed.

- A NixOS machine sends its host name, so `ezberry` resolves as `ezberry.lan` without a static lease `name`. Keep the static lease if it needs a fixed address
- Clients that send no name get none, and phones and Macs often send names like `android-3f2a…` or `Johns-MacBook-Pro`. Give those a static lease with a `name`
- Each VLAN has its own subdomain, so a `printer` on two VLANs does not mix. The names are still visible from every interface (the DNS server cannot tell where a query came from); isolation still blocks the traffic itself. VLAN clients get `domain` as their search domain, so short names find bridge clients, not their own VLAN's
- Names in the hosts file (this router, static leases with a `name`) are looked up first, so they win and a client cannot take one of them

## 🔓 Open Ports

Opens ports on one or more specific interfaces. Each entry in `openPorts` supports:

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `interfaces` | list of str | *required* | Interface names to open the port on |
| `port` | port or str | *required* | Port number or service name (e.g. `22` or `"ssh"`) |
| `protocol` | `"tcp"` or `"udp"` | `"tcp"` | Protocol |
| `rateLimit` | str or null | `null` | Per-source rate limit in nftables format (e.g. `"10/hour"`, `"5/minute"`) |

When `rateLimit` is set, new connections are metered per source using an nftables `meter`: per IPv4 address, per IPv6 /64. Connections within the limit are accepted; those exceeding it are dropped.

```nix
openPorts = [
  { interfaces = [ "eth0" ]; port = "ssh"; rateLimit = "10/hour"; }  # SSH on WAN with brute-force protection
  { interfaces = [ "eth0" ]; port = 443; }                            # HTTPS on WAN
  { interfaces = [ "eth0" ]; port = 51820; protocol = "udp"; }        # WireGuard on WAN
  { interfaces = [ "eth0" "eth1" ]; port = 8080; }                    # HTTP on multiple interfaces
];
```

## 🔀 Port Forwarding

Forwards incoming WAN traffic to an internal host via NAT. Each entry in `wan.forwardPorts` supports:

| Field | Type | Default | Description |
|-------|------|---------|-------------|
| `port` | port | *required* | External port on the WAN interface |
| `host` | str | *required* | Internal host IP address |
| `hostPort` | port or null | `null` | Internal port on the host (defaults to `port`) |
| `protocol` | `"tcp"` or `"udp"` | `"tcp"` | Protocol |

```nix
wan.forwardPorts = [
  { port = 80;    host = "192.168.1.10"; }                          # HTTP → web server
  { port = 443;   host = "192.168.1.10"; }                          # HTTPS → web server
  { port = 25565; host = "192.168.10.5"; hostPort = 25565; }        # Minecraft
  { port = 51821; host = "192.168.1.20"; hostPort = 22; protocol = "tcp"; }  # SSH on non-standard port
];
```

## 🔐 Firewall & NAT Behavior

- **NAT**: Applied to all interfaces in `internalInterfaces` (default: bridge + all VLANs)
- **Masquerading**: By default (`wan.masqueradeOnly = true`) only traffic leaving through `wan.device` is masqueraded, so whatever the router forwards to elsewhere (another VLAN, an [eznetns](eznetns.md) `nat` port forward) sees the real client address. With `wan.masqueradeOnly = false`, traffic from the internal interfaces is masqueraded on every outgoing interface. Using `wan.forwardPorts` always restricts masquerading to the WAN, since port forwards need the external interface to be set.
- **Inter-VLAN isolation**: When `isolateVlans = true`, forwarding between internal interfaces is dropped *before* NAT rules
- **VLAN firewall ports**: `vlanFirewallPorts.allowedTCPPorts` / `allowedUDPPorts` apply to **all VLAN interfaces**; DNS (TCP and UDP 53) is opened on each VLAN with `enableDNS`, and DHCP (UDP 67) on each with `enableDHCPv4`; per-VLAN `vlan.<name>.allowedTCPPorts` / `allowedUDPPorts` are merged on top for that interface only
- **Trusted interfaces**: Listed in `trustedInterfaces` bypass firewall restrictions (default: bridge only)
- **Flow offload** (`flowOffload = true`, off by default): once the firewall has accepted a connection, the rest of its packets skip the routing and firewall path (an nftables flowtable, table `inet ezrouter-offload`, in software), which takes much less CPU. Worth it when the router's CPU limits the speed, e.g. a small board on a gigabit line; check with `top` on the router during a speed test from a client. Covers traffic between the WAN and the bridge and its VLANs, NAT included; traffic to or from any other interface (an [eznetns](eznetns.md) netns, a VPN) keeps the normal path, since an offloaded connection would lose the routing mark eznetns sends its clients into the netns with. Offloaded packets do not pass the forward chain, so its counters and logs only see the start of each connection, and a connection that is already open keeps its path until it ends

## 🌐 DNS Configuration

- `systemd-resolved` is enabled automatically
- DNS listeners (`DNSStubListenerExtra`) are added for:
  - Bridge interface (if `bridge.enableDNS = true`)
  - Each VLAN with `enableDNS = true`
- DHCP servers advertise the router's address as DNS when `enableDNS = true`
- With `forceLocalDNS = true` on the bridge or a VLAN (needs `enableDNS = true` there), its clients that ignore the advertised DNS server still end up on the router:
  - Plain DNS (port 53, IPv4) to any other server is redirected to the router
  - DNS over TLS (port 853) is rejected
  - Plain DNS over IPv6 to other servers is rejected, so clients fall back to IPv4 (the router only answers DNS on IPv4)
  - DNS over HTTPS is not blocked
  - Clients that [eznetns](eznetns.md) routes through a netns (`route.interfaces`, `route.macs`) are left alone, their DNS goes out through the netns

## 📣 mDNS

- `enableMDNS` on the bridge or a VLAN turns on systemd-resolved's mDNS responder there (off by default, never on the WAN); UDP 5353 is opened on that interface
- Over mDNS, `hostname.local` resolves only to that interface's own addresses (e.g. on the bridge: its IPv4 address plus its IPv6 addresses)
- Services in `/etc/systemd/dnssd/*.dnssd` (e.g. Samba, Time Machine) are advertised on every interface with `enableMDNS`
- The router's DNS server does not make up an answer for its own name (`SYSTEMD_RESOLVED_SYNTHESIZE_HOSTNAME=0`). Otherwise resolved would answer `hostname.local` asked over plain DNS (`host`, or clients without mDNS) with every address the router has, the WAN included. `hostname` and `hostname.<domain>` come from the hosts file (the bridge address)
- Asked over plain DNS, `hostname.local` gets the addresses of every link where resolved does mDNS, not only the asking client's subnet. resolved cannot tell which interface a DNS query came in on. Links that systemd-networkd does not manage also do mDNS once it is on globally; [eznetns](eznetns.md) switches it off on its `ve-*` links
- Test from a client with `dns-sd -G v4v6 hostname.local` (macOS) or `avahi-resolve -n hostname.local` (Linux). `host` asks the DNS server, not mDNS
- Do not also enable Avahi on the router: both want UDP 5353

## 🛠️ Troubleshooting

```nix
services.ezrouter.debug = true;  # Enables SYSTEMD_LOG_LEVEL=debug
```

Then check logs:
```bash
journalctl -u systemd-networkd -f
journalctl -u systemd-resolved -f
nft list ruleset  # inspect firewall/NAT rules
```

## 📋 Requirements

- `systemd-networkd` (enabled automatically by the module)
- `nftables` firewall backend (enabled automatically)
- Kernel support for VLANs and bridge networking

## 🔄 Migration Notes (from older versions)

- **VLAN definitions are now minimal**: You **only** need to specify `id`. `address` and `subnetId` are optional and auto-derived.
- **`wan.keepConfiguration` default is now `null`**: If you previously relied on a default value, set it explicitly.
- **`wan.keepConfiguration` is now an enum or null**: If you previously used `true`, replace with `"yes"` or `"static"` depending on desired behavior.
- **`wan.masqueradeOnly` is now `true` by default**: Internal traffic is only masqueraded when it leaves through `wan.device`. Set it to `false` if you rely on masquerading towards another interface: a VPN tunnel on the router itself, a second uplink, PPPoE where traffic leaves through `ppp0` rather than `wan.device`, or devices on other VLANs that only answer the router's address (with `isolateVlans = false`).
- **`bridge.vlanFiltering` is off by default**: ports carry every VLAN as before. Turn it on to give each port only the VLANs in `bridge.ports`. Ports in `devices` are then on the LAN only, so a trunk to a switch or access point must be listed in `bridge.ports.<dev>.tagged`, and the first switch needs a reboot.
- **Strict reverse-path filtering and no LLMNR**: `networking.firewall.checkReversePath` is `true` (the NixOS default is `"loose"`) and `services.resolved` has LLMNR off. Both are `mkDefault`, so set them yourself to override, e.g. `checkReversePath = "loose"` if you route asymmetrically.
- **`internalInterfaces` must list the bridge and every VLAN**: the build fails otherwise, since an interface left out is neither isolated nor NATed.
- **Firewall ports apply to VLANs only**: `vlanFirewallPorts` now affects VLAN interfaces explicitly, not the bridge.

---

*Minimal router config for NixOS — just works.* 🚀
