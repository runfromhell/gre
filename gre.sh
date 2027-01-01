#!/bin/bash

CYAN=$(tput setaf 6 2>/dev/null)
GREEN=$(tput setaf 2 2>/dev/null)
YELLOW=$(tput setaf 3 2>/dev/null)
RED=$(tput setaf 1 2>/dev/null)
RESET=$(tput sgr0 2>/dev/null)

TUN_NAME="gre-tun"
IP_IRAN_TUN="132.168.30.2"
IP_FOREIGN_TUN="132.168.30.1"

if [[ $EUID -ne 0 ]]; then
    echo -e "${RED}[!] Please run as root (use sudo).${RESET}"
    exit 1
fi

echo -e "${CYAN}"
echo "===================================="
echo "        GitHub: runfromhell"
echo "    GRE Tunnel Manager Script"
echo "===================================="
echo -e "${RESET}"

echo "Select an option:"
echo "1 - Install GRE Tunnel (IRAN)"
echo "2 - Install GRE Tunnel (FOREIGN)"
echo "3 - Uninstall / Cleanup (IRAN)"
echo "4 - Uninstall / Cleanup (FOREIGN)"
read -p "Enter 1-4: " OPTION

case "$OPTION" in
    1)
        read -p "Enter IRAN server IP: " IP_IRAN
        read -p "Enter FOREIGN server IP: " IP_FOREIGN
        echo -e "${YELLOW}[*] Setting up IRAN server...${RESET}"

        ip tunnel del "$TUN_NAME" 2>/dev/null
        ip tunnel add "$TUN_NAME" mode gre local "$IP_IRAN" remote "$IP_FOREIGN" ttl 255
        ip link set "$TUN_NAME" up
        ip addr add "${IP_IRAN_TUN}/30" dev "$TUN_NAME"

        sysctl -w net.ipv4.ip_forward=1
        iptables -t nat -A PREROUTING -p tcp --dport 22 -j DNAT --to-destination "$IP_IRAN_TUN"
        iptables -t nat -A PREROUTING -j DNAT --to-destination "$IP_FOREIGN_TUN"
        iptables -t nat -A POSTROUTING -j MASQUERADE

        echo -e "${GREEN}[✓] IRAN GRE tunnel configured successfully.${RESET}"
        ;;
    2)
        read -p "Enter IRAN server IP: " IP_IRAN
        read -p "Enter FOREIGN server IP: " IP_FOREIGN
        echo -e "${YELLOW}[*] Setting up FOREIGN server...${RESET}"

        ip tunnel del "$TUN_NAME" 2>/dev/null
        ip tunnel add "$TUN_NAME" mode gre local "$IP_FOREIGN" remote "$IP_IRAN" ttl 255
        ip link set "$TUN_NAME" up
        ip addr add "${IP_FOREIGN_TUN}/30" dev "$TUN_NAME"

        iptables -A INPUT --proto icmp -j DROP

        echo -e "${GREEN}[✓] FOREIGN GRE tunnel configured successfully.${RESET}"
        ;;
    3)
        echo -e "${YELLOW}[*] Cleaning up IRAN server...${RESET}"

        iptables -t nat -D PREROUTING -p tcp --dport 22 -j DNAT --to-destination "$IP_IRAN_TUN" 2>/dev/null
        iptables -t nat -D PREROUTING -j DNAT --to-destination "$IP_FOREIGN_TUN" 2>/dev/null
        iptables -t nat -D POSTROUTING -j MASQUERADE 2>/dev/null

        ip link set "$TUN_NAME" down 2>/dev/null
        ip tunnel del "$TUN_NAME" 2>/dev/null
        sysctl -w net.ipv4.ip_forward=0

        echo -e "${GREEN}[✓] IRAN cleanup finished.${RESET}"
        ;;
    4)
        echo -e "${YELLOW}[*] Cleaning up FOREIGN server...${RESET}"

        iptables -D INPUT --proto icmp -j DROP 2>/dev/null
        ip link set "$TUN_NAME" down 2>/dev/null
        ip tunnel del "$TUN_NAME" 2>/dev/null

        echo -e "${GREEN}[✓] FOREIGN cleanup finished.${RESET}"
        ;;
    *)
        echo -e "${RED}[!] Invalid selection. Please enter 1 to 4.${RESET}"
        exit 1
        ;;
esac
