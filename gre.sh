#!/bin/bash

CYAN=$(tput setaf 6 2>/dev/null)
GREEN=$(tput setaf 2 2>/dev/null)
YELLOW=$(tput setaf 3 2>/dev/null)
RED=$(tput setaf 1 2>/dev/null)
RESET=$(tput sgr0 2>/dev/null)

TUN_NAME="gre-tun"
OLD_TUN_NAME="vatan-m2"
IP_IRAN_TUN="132.168.30.2"
IP_FOREIGN_TUN="132.168.30.1"

if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}[!] Please run as root (use sudo).${RESET}"
    exit 1
fi

show_banner() {
    clear
    echo -e "${CYAN}"
    echo "===================================="
    echo "        GitHub: runfromhell"
    echo "    GRE Tunnel Manager Script"
    echo "   https://github.com/runfromhell/gre"
    echo "===================================="
    echo -e "${RESET}"
}

clean_iran() {
    echo -e "${YELLOW}[*] Cleaning IRAN server...${RESET}"
    iptables -t nat -D PREROUTING -p tcp --dport 22 -j DNAT --to-destination "$IP_IRAN_TUN" 2>/dev/null
    iptables -t nat -D PREROUTING -j DNAT --to-destination "$IP_FOREIGN_TUN" 2>/dev/null
    iptables -t nat -D POSTROUTING -j MASQUERADE 2>/dev/null

    for tun in "$TUN_NAME" "$OLD_TUN_NAME"; do
        if ip link show "$tun" >/dev/null 2>&1; then
            ip link set "$tun" down
            ip tunnel del "$tun"
            echo -e "${GREEN}[+] Tunnel '$tun' removed.${RESET}"
        fi
    done

    sysctl -w net.ipv4.ip_forward=0 >/dev/null
    echo -e "${GREEN}[✓] IRAN cleanup completed.${RESET}"
}

clean_foreign() {
    echo -e "${YELLOW}[*] Cleaning FOREIGN server...${RESET}"
    iptables -D INPUT --proto icmp -j DROP 2>/dev/null

    for tun in "$TUN_NAME" "$OLD_TUN_NAME"; do
        if ip link show "$tun" >/dev/null 2>&1; then
            ip link set "$tun" down
            ip tunnel del "$tun"
            echo -e "${GREEN}[+] Tunnel '$tun' removed.${RESET}"
        fi
    done

    echo -e "${GREEN}[✓] FOREIGN cleanup completed.${RESET}"
}

auto_clean() {
    echo -e "${YELLOW}[*] Auto-detecting and cleaning GRE tunnel...${RESET}"

    # حذف تمام رول‌های احتمالی ایران
    iptables -t nat -D PREROUTING -p tcp --dport 22 -j DNAT --to-destination "$IP_IRAN_TUN" 2>/dev/null
    iptables -t nat -D PREROUTING -j DNAT --to-destination "$IP_FOREIGN_TUN" 2>/dev/null
    iptables -t nat -D POSTROUTING -j MASQUERADE 2>/dev/null

    # حذف رول ICMP خارج
    iptables -D INPUT --proto icmp -j DROP 2>/dev/null

    # حذف اینترفیس‌های تونل (جدید یا قدیمی)
    for tun in "$TUN_NAME" "$OLD_TUN_NAME"; do
        if ip link show "$tun" >/dev/null 2>&1; then
            ip link set "$tun" down
            ip tunnel del "$tun"
            echo -e "${GREEN}[+] Tunnel '$tun' removed.${RESET}"
        fi
    done

    echo -e "${GREEN}[✓] Auto-cleanup finished.${RESET}"
    echo -e "${YELLOW}[i] Note: If this is IRAN server and you don't use Docker/VPN, run: sysctl -w net.ipv4.ip_forward=0${RESET}"
}

install_iran() {
    read -p "Enter IRAN server IP: " IP_IRAN
    read -p "Enter FOREIGN server IP: " IP_FOREIGN
    echo -e "${YELLOW}[*] Setting up IRAN server...${RESET}"

    ip tunnel del "$TUN_NAME" 2>/dev/null
    ip tunnel add "$TUN_NAME" mode gre local "$IP_IRAN" remote "$IP_FOREIGN" ttl 255
    ip link set "$TUN_NAME" up
    ip addr add "${IP_IRAN_TUN}/30" dev "$TUN_NAME"

    sysctl -w net.ipv4.ip_forward=1 >/dev/null
    iptables -t nat -A PREROUTING -p tcp --dport 22 -j DNAT --to-destination "$IP_IRAN_TUN"
    iptables -t nat -A PREROUTING -j DNAT --to-destination "$IP_FOREIGN_TUN"
    iptables -t nat -A POSTROUTING -j MASQUERADE

    echo -e "${GREEN}[✓] IRAN GRE tunnel configured successfully.${RESET}"
}

install_foreign() {
    read -p "Enter IRAN server IP: " IP_IRAN
    read -p "Enter FOREIGN server IP: " IP_FOREIGN
    echo -e "${YELLOW}[*] Setting up FOREIGN server...${RESET}"

    ip tunnel del "$TUN_NAME" 2>/dev/null
    ip tunnel add "$TUN_NAME" mode gre local "$IP_FOREIGN" remote "$IP_IRAN" ttl 255
    ip link set "$TUN_NAME" up
    ip addr add "${IP_FOREIGN_TUN}/30" dev "$TUN_NAME"

    iptables -A INPUT --proto icmp -j DROP

    echo -e "${GREEN}[✓] FOREIGN GRE tunnel configured successfully.${RESET}"
}

show_status() {
    echo -e "${CYAN}--- Tunnel Interfaces ---${RESET}"
    ip addr show "$TUN_NAME" 2>/dev/null || echo "Interface '$TUN_NAME': Not found"
    ip addr show "$OLD_TUN_NAME" 2>/dev/null || true

    echo -e "\n${CYAN}--- NAT Rules ---${RESET}"
    iptables -t nat -L -n -v | grep -E "132.168.30|MASQUERADE" || echo "No GRE NAT rules found."

    echo -e "\n${CYAN}--- ICMP Rule (INPUT) ---${RESET}"
    iptables -L INPUT -n -v | grep -i icmp || echo "No ICMP DROP rule found."

    echo -e "\n${CYAN}--- IP Forward ---${RESET}"
    sysctl net.ipv4.ip_forward
}

show_banner

echo "Select an option:"
echo "1) Install GRE Tunnel - IRAN"
echo "2) Install GRE Tunnel - FOREIGN"
echo "3) Uninstall / Clean - IRAN"
echo "4) Uninstall / Clean - FOREIGN"
echo "5) Auto Clean (Remove Everything Automatically)"
echo "6) Check Status"
echo "0) Exit"
echo ""
read -p "Enter choice [0-6]: " OPTION

case "$OPTION" in
    1) install_iran ;;
    2) install_foreign ;;
    3) clean_iran ;;
    4) clean_foreign ;;
    5) auto_clean ;;
    6) show_status ;;
    0) exit 0 ;;
    *)
        echo -e "${RED}[!] Invalid selection.${RESET}"
        exit 1
        ;;
esac
