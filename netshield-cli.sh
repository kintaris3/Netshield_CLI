#!/usr/bin/env bash

# Colors for terminal readability
BOLD='\033[1m'
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

print_banner() {
    clear
    cat << "BANNER_EOF"
 _   _      _   ____  _     _      _     _    ____ _     ___ 
| \ | | ___| |_/ ___|| |__ (_) ___| | __| |  / ___| |   |_ _|
|  \| |/ _ \ __\___ \| '_ \| |/ _ \ |/ _` | | |   | |    | | 
| |\  |  __/ |_ ___) | | | | |  __/ | (_| | | |___| |___ | | 
|_| \_|\___|\__|____/|_| |_|_|\___|_|\__,_|  \____|_____|___|
                                                             
        /\_/\
       ( o.o )   "Lock down your traffic & tame your Wi-Fi!"
        > ^ <

        Code written by Christopher G. Pitts Jr.
        More open-source Linux tools: https://github.com/kintaris3
BANNER_EOF
    echo ""
}

pause_prompt() {
    echo ""
    read -p "Press Enter to return to the NetShield CLI Menu..."
}

# Cross-distro helper to ensure network utilities are present
ensure_net_tools() {
    local MISSING=()
    command -v ufw >/dev/null 2>&1 || MISSING+=("ufw")
    command -v nmcli >/dev/null 2>&1 || MISSING+=("network-manager")
    command -v ss >/dev/null 2>&1 || MISSING+=("iproute2")
    command -v curl >/dev/null 2>&1 || MISSING+=("curl")

    if [ ${#MISSING[@]} -gt 0 ]; then
        echo -e "${YELLOW}Missing network tools detected:${NC} ${MISSING[*]}"
        read -p "Install missing network utilities automatically now? [Y/n]: " INST_NET
        if [[ "${INST_NET:-Y}" =~ ^[Yy]$ ]]; then
            sudo -v
            if command -v apt >/dev/null 2>&1; then
                sudo apt update && sudo apt install -y "${MISSING[@]}"
            elif command -v dnf >/dev/null 2>&1; then
                sudo dnf install -y ufw NetworkManager iproute curl
            fi
            echo -e "${GREEN}Network utilities ready!${NC}\n"
        fi
    fi
}

# --- MODULE 1: ENCRYPTED DNS PRIVACY PRESETS ---
configure_dns() {
    print_banner
    echo -e "${BOLD}${CYAN}=== [1] Encrypted DNS Privacy Presets (DNS-over-TLS) ===${NC}"
    echo "By default, your ISP can see every domain name your computer looks up."
    echo "Encrypted DNS (DoT) wraps those lookups in TLS encryption."
    echo ""
    echo "  1) Quad9 Security (9.9.9.9) — Blocks malware/phishing, zero logging"
    echo "  2) AdGuard DNS (94.140.14.14) — Blocks ads, trackers, and analytics"
    echo "  3) Cloudflare Speed (1.1.1.1) — Ultra-fast encrypted DNS, no filtering"
    echo "  4) Restore Automatic / ISP Default (Use for hotel/airport login portals)"
    echo "  5) Return to Main Menu"
    echo ""
    read -p "Select a DNS preset [1-5]: " DNS_CHOICE

    case $DNS_CHOICE in
        1|2|3)
            sudo -v
            if ! systemctl is-active --quiet systemd-resolved 2>/dev/null; then
                echo -e "${YELLOW}Note: systemd-resolved is not active on this distro.${NC}"
                echo "Enable systemd-resolved first or configure DNS inside NetworkManager."
                return 1
            fi

            sudo mkdir -p /etc/systemd/resolved.conf.d
            if [ "$DNS_CHOICE" == "1" ]; then
                LABEL="Quad9 Security"
                DNS_SERVERS="9.9.9.9#dns.quad9.net 149.112.112.112#dns.quad9.net"
            elif [ "$DNS_CHOICE" == "2" ]; then
                LABEL="AdGuard DNS (Ad & Tracker Block)"
                DNS_SERVERS="94.140.14.14#dns.adguard-dns.com 94.140.15.15#dns.adguard-dns.com"
            else
                LABEL="Cloudflare Speed"
                DNS_SERVERS="1.1.1.1#one.one.one.one 1.0.0.1#one.one.one.one"
            fi

            cat << EOF | sudo tee /etc/systemd/resolved.conf.d/netshield-dns.conf > /dev/null
[Resolve]
DNS=$DNS_SERVERS
DNSOverTLS=yes
EOF
            sudo systemctl restart systemd-resolved
            echo -e "\n${GREEN}${LABEL} with DNS-over-TLS is now active!${NC}"
            echo -e "\n${YELLOW}--- Live Verification ---${NC}"
            resolvectl status 2>/dev/null | grep -E "Current DNS Server:|DNS Servers:|DNSOverTLS:" | head -n 6
            ;;
        4)
            sudo -v
            sudo rm -f /etc/systemd/resolved.conf.d/netshield-dns.conf
            sudo systemctl restart systemd-resolved 2>/dev/null || true
            echo -e "\n${GREEN}Restored automatic/ISP DNS settings!${NC}"
            ;;
        *)
            return 0
            ;;
    esac
}

# --- MODULE 2: UFW FIREWALL & WI-FI MAC RANDOMIZATION ---
firewall_and_mac() {
    print_banner
    echo -e "${BOLD}${CYAN}=== [2] Plain-English Firewall & Wi-Fi MAC Privacy ===${NC}"
    ensure_net_tools
    echo ""
    echo "  1) Firewall: Home / Standard Shield (Block incoming, allow LAN discovery)"
    echo "  2) Firewall: Public Wi-Fi Lockdown (Block ALL incoming & local discovery)"
    echo "  3) Firewall: LAN / Local Access Mode (Allow local subnet SSH & KDE Connect)"
    echo "  4) Wi-Fi MAC Randomization: Enable (Hides hardware MAC on public Wi-Fi)"
    echo "  5) Wi-Fi MAC Randomization: Disable (Use real MAC for home router filters)"
    echo "  6) Return to Main Menu"
    echo ""
    read -p "Select an option [1-6]: " FW_CHOICE

    case $FW_CHOICE in
        1)
            sudo -v
            echo -e "\n${CYAN}--> Applying Home / Standard Shield...${NC}"
            sudo ufw --force reset > /dev/null
            sudo ufw default deny incoming > /dev/null
            sudo ufw default allow outgoing > /dev/null
            # Allow local mDNS/printing discovery on private LANs
            sudo ufw allow from 192.168.0.0/16 to any port 5353 proto udp > /dev/null
            sudo ufw allow from 10.0.0.0/8 to any port 5353 proto udp > /dev/null
            sudo ufw --force enable
            echo -e "${GREEN}Home / Standard Shield active! Unsolicited internet traffic is blocked.${NC}"
            ;;
        2)
            sudo -v
            echo -e "\n${CYAN}--> Applying Public Wi-Fi / Travel Lockdown...${NC}"
            sudo ufw --force reset > /dev/null
            sudo ufw default deny incoming > /dev/null
            sudo ufw default allow outgoing > /dev/null
            sudo ufw --force enable
            echo -e "${GREEN}Public Wi-Fi Lockdown active! Zero incoming ports or local discovery exposed.${NC}"
            ;;
        3)
            sudo -v
            echo -e "\n${CYAN}--> Applying LAN / Local Access Mode...${NC}"
            sudo ufw --force reset > /dev/null
            sudo ufw default deny incoming > /dev/null
            sudo ufw default allow outgoing > /dev/null
            sudo ufw allow from 192.168.0.0/16 to any port 22 proto tcp > /dev/null
            sudo ufw allow from 10.0.0.0/8 to any port 22 proto tcp > /dev/null
            sudo ufw allow from 192.168.0.0/16 to any port 1714:1764 proto udp > /dev/null
            sudo ufw allow from 192.168.0.0/16 to any port 1714:1764 proto tcp > /dev/null
            sudo ufw --force enable
            echo -e "${GREEN}LAN Mode active! SSH & KDE Connect allowed strictly from local networks.${NC}"
            ;;
        4)
            sudo -v
            echo -e "\n${CYAN}--> Enabling Wi-Fi MAC address randomization...${NC}"
            sudo mkdir -p /etc/NetworkManager/conf.d
            cat << 'EOF' | sudo tee /etc/NetworkManager/conf.d/netshield-mac-random.conf > /dev/null
[device]
wifi.scan-rand-mac-address=yes

[connection]
wifi.cloned-mac-address=random
EOF
            sudo systemctl restart NetworkManager
            echo -e "${GREEN}MAC randomization enabled! A fresh virtual MAC is generated per connection.${NC}"
            ;;
        5)
            sudo -v
            sudo rm -f /etc/NetworkManager/conf.d/netshield-mac-random.conf
            sudo systemctl restart NetworkManager
            echo -e "${GREEN}Reverted to your Wi-Fi adapter's permanent hardware MAC address.${NC}"
            ;;
        *)
            return 0
            ;;
    esac
}

# --- MODULE 3: WI-FI CHANNEL SCANNER, JITTER TEST & REPAIR ---
wifi_and_jitter() {
    print_banner
    echo -e "${BOLD}${CYAN}=== [3] Wi-Fi Channel Analyzer, Jitter Test & Repair ===${NC}"
    ensure_net_tools
    echo ""
    echo "  1) Scan Nearby Wi-Fi Networks & Channel Congestion"
    echo "  2) Router vs. ISP Latency & Jitter Test (Pinpoint lag bottlenecks)"
    echo "  3) Flush DNS Cache & Reset NetworkManager (Fix stuck connections)"
    echo "  4) Return to Main Menu"
    echo ""
    read -p "Select an option [1-4]: " WIFI_CHOICE

    case $WIFI_CHOICE in
        1)
            echo -e "\n${CYAN}--> Scanning nearby wireless networks...${NC}"
            nmcli device wifi rescan 2>/dev/null || true
            sleep 2
            echo ""
            nmcli -f IN-USE,SSID,CHAN,FREQ,SIGNAL,SECURITY device wifi list
            echo ""
            echo -e "${YELLOW}Tip:${NC} Channels 1, 6, and 11 are 2.4GHz (longer range, often crowded)."
            echo "Channels 36-165 are 5GHz (faster speeds, less interference)."
            ;;
        2)
            GATEWAY=$(ip route | awk '/default/ {print $3}' | head -n 1)
            echo -e "\n${CYAN}--> Running 10-packet latency & jitter test...${NC}"
            echo "This compares your local router against the open internet to show"
            echo "whether lag comes from your Wi-Fi/router or your ISP."
            echo ""

            if [ -n "$GATEWAY" ]; then
                echo -e "${YELLOW}[Step A] Pinging Local Router Gateway ($GATEWAY)...${NC}"
                ping -c 10 -i 0.2 "$GATEWAY" | tail -n 2
            else
                echo -e "${RED}No default router gateway detected.${NC}"
            fi

            echo ""
            echo -e "${YELLOW}[Step B] Pinging Internet DNS (9.9.9.9)...${NC}"
            ping -c 10 -i 0.2 9.9.9.9 | tail -n 2

            echo ""
            echo -e "${GREEN}How to read this:${NC}"
            echo "  - High 'mdev' (jitter > 15ms) or packet loss on Step A = Wi-Fi interference or router congestion."
            echo "  - Low Step A (< 5ms) but high Step B = ISP or upstream internet congestion."
            ;;
        3)
            sudo -v
            echo -e "\n${CYAN}--> Flushing DNS caches & restarting NetworkManager...${NC}"
            sudo resolvectl flush-caches 2>/dev/null || true
            sudo systemctl restart NetworkManager
            sleep 2
            echo -e "${GREEN}Network stack refreshed!${NC}"
            ;;
        *)
            return 0
            ;;
    esac
}

# --- MODULE 4: NETWORK SECURITY & EXPOSURE AUDIT ---
security_audit() {
    print_banner
    echo -e "${BOLD}${CYAN}=== [4] Network Security & Exposure Audit ===${NC}"
    ensure_net_tools

    LOCAL_IP=$(hostname -I | awk '{print $1}')
    GATEWAY=$(ip route | awk '/default/ {print $3}' | head -n 1)
    PUB_IP=$(curl -s --max-time 4 https://ifconfig.me || echo "Unavailable (Offline or blocked)")

    echo -e "\n${YELLOW}--- IP & Routing Summary ---${NC}"
    echo "  Local LAN IP:   ${LOCAL_IP:-None}"
    echo "  Router Gateway: ${GATEWAY:-None}"
    echo "  Public IP:      $PUB_IP"

    echo -e "\n${YELLOW}--- DNS & Privacy Status ---${NC}"
    if [ -f /etc/systemd/resolved.conf.d/netshield-dns.conf ]; then
        DNS_MODE=$(grep "^DNS=" /etc/systemd/resolved.conf.d/netshield-dns.conf | cut -d= -f2)
        echo -e "  Encrypted DNS:  ${GREEN}ENABLED ($DNS_MODE)${NC}"
    else
        echo -e "  Encrypted DNS:  ${YELLOW}Default / Unencrypted ISP DNS${NC}"
    fi

    if [ -f /etc/NetworkManager/conf.d/netshield-mac-random.conf ]; then
        echo -e "  Wi-Fi MAC Rand: ${GREEN}ENABLED (Randomized per connection)${NC}"
    else
        echo -e "  Wi-Fi MAC Rand: ${YELLOW}OFF (Using hardware MAC address)${NC}"
    fi

    echo -e "\n${YELLOW}--- Firewall & VPN Status ---${NC}"
    if command -v ufw >/dev/null 2>&1; then
        UFW_STATE=$(sudo ufw status 2>/dev/null | head -n 1)
        echo "  UFW Firewall:   $UFW_STATE"
    fi

    VPN_IF=$(ip -o link show | awk -F': ' '{print $2}' | grep -E "^(wg|tun|tap|tailscale|proton|nord)" | paste -sd ", " -)
    if [ -n "$VPN_IF" ]; then
        echo -e "  VPN Interface:  ${GREEN}ACTIVE ($VPN_IF)${NC}"
    else
        echo "  VPN Interface:  None detected"
    fi

    echo -e "\n${YELLOW}--- Open Listening Ports on This Machine ---${NC}"
    ss -tuln | awk 'NR>1 {print "  " $1 " -> " $5}' | sort -u
    echo -e "\n${CYAN}Note:${NC} Ports bound to 127.0.0.1 or 127.0.0.53 are local-only (safe)."
    echo "Ports bound to 0.0.0.0 or [::] are reachable from your network unless blocked by UFW."
}

# --- MAIN MENU LOOP ---
while true; do
    print_banner
    echo -e "${BOLD}${CYAN}Select a NetShield CLI Module:${NC}"
    echo "  1) Encrypted DNS Privacy Presets (Quad9, AdGuard, Cloudflare DoT)"
    echo "  2) Plain-English UFW Firewall Profiles & Wi-Fi MAC Randomization"
    echo "  3) Wi-Fi Channel Scanner, Router vs. ISP Jitter Test & Repair"
    echo "  4) Network Security & Exposure Audit (Read-Only Check)"
    echo "  5) Exit"
    echo ""
    read -p "Enter your choice [1-5]: " CHOICE

    case $CHOICE in
        1) configure_dns; pause_prompt ;;
        2) firewall_and_mac; pause_prompt ;;
        3) wifi_and_jitter; pause_prompt ;;
        4) security_audit; pause_prompt ;;
        5)
            echo "Exiting NetShield CLI. Stay safe out there!"
            exit 0
            ;;
        *)
            echo -e "${RED}Invalid option. Please enter 1-5.${NC}"
            sleep 1
            ;;
    esac
done
