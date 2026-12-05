# NetShield CLI

A beginner-friendly terminal network privacy, firewall, and Wi-Fi troubleshooting toolkit for Linux—complete with a custom ASCII mascot.

![Preview](Netshield_Preview.png)

## Features
- **1-Click Encrypted DNS Privacy Presets (DNS-over-TLS):** Switch effortlessly between **Quad9 Security** (malware/phishing blocking), **AdGuard DNS** (system-wide ad & tracker blocking), **Cloudflare Speed** (`1.1.1.1`), or restore automatic ISP DNS for captive login portals—with live `resolvectl` verification.
- **Plain-English UFW Firewall Profiles:** Choose between **Home / Standard Shield** (blocks unsolicited internet traffic while allowing LAN printers/discovery), **Public Wi-Fi Lockdown** (blocks all incoming connections & local discovery), or **LAN / Local Access Mode** (allows subnet-only SSH & KDE Connect).
- **Wi-Fi MAC Address Randomization:** One-click toggle to randomize your Wi-Fi adapter's virtual MAC address per connection on public hotspots, or revert to your hardware MAC for home router filters.
- **Wi-Fi Channel Analyzer & Router vs. ISP Jitter Test:** Scan nearby wireless channels for 2.4GHz/5GHz congestion, run side-by-side latency/jitter diagnostics against your local router gateway vs. `9.9.9.9` to pinpoint lag bottlenecks, or flush stuck DNS caches in one keypress.
- **Network Security & Exposure Audit:** Read-only overview of your local/public IPs, DNS encryption status, MAC randomization state, UFW firewall status, active VPN interfaces, and open listening ports.

## Installation & Quick Start

### Option 1: Instant Run on Any Linux Distro (No Download Needed)
Run directly in your terminal:
```bash
bash <(wget -qO- [https://raw.githubusercontent.com/kintaris3/NetShield-CLI/main/netshield-cli.sh](https://raw.githubusercontent.com/kintaris3/NetShield-CLI/main/netshield-cli.sh))
```

### Option 2: Install as a Desktop App on Ubuntu / Debian / Mint (`.deb`)
```bash
wget [https://github.com/kintaris3/NetShield-CLI/releases/download/v1.0/NetShieldCLI_v1.0.zip](https://github.com/kintaris3/NetShield-CLI/releases/download/v1.0/NetShieldCLI_v1.0.zip) && unzip NetShieldCLI_v1.0.zip && sudo apt install ./NetShieldCLI_v1.0/netshield-cli_1.0_all.deb
```

### Option 3: Manual Download
1. Download `NetShieldCLI_v1.0.zip` from the [Releases](https://github.com/kintaris3/NetShield-CLI/releases) page.
2. Right-click `NetShieldCLI_v1.0.zip` and select **Extract Here**.
3. Open the `NetShieldCLI_v1.0` folder and double-click `netshield-cli_1.0_all.deb` to install via App Center, or run `sudo apt install ./NetShieldCLI_v1.0/netshield-cli_1.0_all.deb`.
4. Press the **Super** key and launch **NetShield CLI**.

---

### More Open-Source Linux Tools by [kintaris3](https://github.com/kintaris3)
Check out **RescueBench** and **The Ultimate Ubuntu Suite** (`Kickstart`, `Updater`, `Rescue`, `Backup`, `Retro`, and `Revival`) at [github.com/kintaris3](https://github.com/kintaris3).
