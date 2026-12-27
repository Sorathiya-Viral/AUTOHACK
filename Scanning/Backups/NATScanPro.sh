#!/usr/bin/env bash
# Scanning/NATScanPro.sh

# Description   : Advanced Automated Network Scanning Script using Nmap with Stealth/Evasion Techniques
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 4.0
# Date          : 17-Aug-2024


set -euo pipefail
IFS=$'\n\t'

# ====== Dependency Handling ======
REQUIRED_CMDS=(nmap xsltproc arp-scan whiptail macchanger anonsurf)

detect_package_manager() {
    if command -v apt-get >/dev/null 2>&1; then
        echo "apt-get"
        echo "apt-get"
    elif command -v yum >/dev/null 2>&1; then
        echo "yum"
    elif command -v dnf >/dev/null 2>&1; then
        echo "dnf"
    elif command -v pacman >/dev/null 2>&1; then
        echo "pacman"
    elif command -v zypper >/dev/null 2>&1; then
        echo "zypper"
    else
        echo ""
    fi
}

install_package() {
    local pkg=$1
    local pm=$2
    case "$pm" in
        apt-get)
            sudo apt-get update -qq
            sudo apt-get install -y -qq "$pkg"
            ;;
        yum)
            sudo yum install -y -q "$pkg"
            ;;
        dnf)
            sudo dnf install -y -q "$pkg"
            ;;
        pacman)
            sudo pacman -Sy --noconfirm "$pkg"
            ;;
        zypper)
            sudo zypper install -y -q "$pkg"
            ;;
        *)
            echo "Unsupported package manager. Please install $pkg manually."
            return 1
            ;;
    esac
}

get_package_name() {
    local cmd=$1
    case "$cmd" in
        xsltproc) echo "libxslt1.1" ;; # Debian/Ubuntu
        arp-scan) echo "arp-scan" ;;
        whiptail) echo "whiptail" ;;
        nmap) echo "nmap" ;;
        macchanger) echo "macchanger" ;;
        anonsurf) echo "anonsurf" ;;
        *) echo "$cmd" ;;
    esac
}

check_and_install_dependencies() {
    local pm
    pm=$(detect_package_manager)
    if [ -z "$pm" ]; then
        echo "No supported package manager found. Please install dependencies manually."
        exit 1
    fi

    for cmd in "${REQUIRED_CMDS[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            local pkg
            pkg=$(get_package_name "$cmd")
            echo "Installing missing dependency: $pkg"
            install_package "$pkg" "$pm" || {
                echo "Failed to install $pkg. Please install it manually."
                exit 1
            }
        fi
    done
}

check_and_install_dependencies >/dev/null 2>&1

# ====== Color Definitions ======
RED="\033[31m"
GREEN="\033[32m"
YELLOW="\033[33m"
CYAN="\033[36m"
RESET="\033[0m"

# ====== Output Directories ======
# OUTPUT_DIR="./Output"
OUTPUT_DIR="$HOME/Output"
XML_OUTPUT_DIR="$OUTPUT_DIR/Xml"
HTML_OUTPUT_DIR="$OUTPUT_DIR/Web_View"
COMMAND_LOG="$OUTPUT_DIR/command_log.txt"
mkdir -p "$XML_OUTPUT_DIR" "$HTML_OUTPUT_DIR"
: > "$COMMAND_LOG"

# ====== Stealth/Evasion Functions ======
STEALTH_ALL=false
STEALTH_CHOICES=""

random_delay() {
    if [[ "$STEALTH_ALL" = true || "$STEALTH_CHOICES" == *1* ]]; then
        DELAY=$((RANDOM % 21 + 10))
        echo -e "${YELLOW}[*] Sleeping for $DELAY seconds for stealth...${RESET}"
        sleep "$DELAY"
    fi
}

spoof_mac() {
    if [[ "$STEALTH_ALL" = true || "$STEALTH_CHOICES" == *2* ]]; then
        IFACE=$(ip route | grep default | awk '{print $5}' | head -n1)
        if command -v macchanger >/dev/null 2>&1; then
            sudo ifconfig "$IFACE" down
            sudo macchanger -r "$IFACE"
            sudo ifconfig "$IFACE" up
            echo -e "${CYAN}[*] MAC address changed for $IFACE${RESET}"
        else
            echo -e "${RED}[!] macchanger not found. Skipping MAC spoofing.${RESET}"
        fi
    fi
}

change_ip() {
    if [[ "$STEALTH_ALL" = true || "$STEALTH_CHOICES" == *3* ]]; then
        if command -v anonsurf >/dev/null 2>&1; then
            sudo anonsurf changeid
            echo -e "${CYAN}[*] IP changed using anonsurf.${RESET}"
        else
            echo -e "${RED}[!] anonsurf not found. Skipping IP change.${RESET}"
        fi
    fi
}

setup_proxy() {
    if [[ "$STEALTH_ALL" = true || "$STEALTH_CHOICES" == *5* ]]; then
        export NMAP_PROXY="--proxies socks4://127.0.0.1:9050"
        echo -e "${CYAN}[*] Proxy/Tor enabled for Nmap (ensure Tor is running on 9050).${RESET}"
    else
        export NMAP_PROXY=""
    fi
}

set_timing_profile() {
    if [[ "$STEALTH_ALL" = true || "$STEALTH_CHOICES" == *6* ]]; then
        echo "Select Timing Profile:"
        echo "1. Paranoid (-T0)"
        echo "2. Sneaky (-T1)"
        echo "3. Polite (-T2)"
        echo "4. Normal (-T3)"
        echo "5. Aggressive (-T4)"
        echo "6. Insane (-T5)"
        read -r -p "Enter timing (1-6, default 1): " TIMING_CHOICE
        case "$TIMING_CHOICE" in
            2) export NMAP_TIMING="-T1" ;;
            3) export NMAP_TIMING="-T2" ;;
            4) export NMAP_TIMING="-T3" ;;
            5) export NMAP_TIMING="-T4" ;;
            6) export NMAP_TIMING="-T5" ;;
            *) export NMAP_TIMING="-T0" ;;
        esac
    else
        export NMAP_TIMING=""
    fi
}

build_stealth_nmap_opts() {
    STEALTH_OPTS=""
    if [[ "$STEALTH_ALL" = true || "$STEALTH_CHOICES" == *4* ]]; then
        STEALTH_OPTS+=" -f"
        STEALTH_OPTS+=" -D RND:10"
        STEALTH_OPTS+=" --randomize-hosts"
        STEALTH_OPTS+=" --scan-delay 500ms"
        STEALTH_OPTS+=" --spoof-mac 0"
        STEALTH_OPTS+=" -g $((RANDOM%65535+1))"
        STEALTH_OPTS+=" --badsum"
    fi
    export NMAP_STEALTH_OPTS="$STEALTH_OPTS"
}

# ====== Global Error Trap ======
trap 'echo -e "${RED}[!] An error occurred. Check $COMMAND_LOG for details. Continuing...${RESET}"' ERR

# ====== User Input ======
echo
echo -e "${YELLOW}[+] Required Information ⬎ ${RESET}"
echo

read -r -p "Enter Target IP / Domain Name : " TARGET

if [ -z "$TARGET" ]; then
    echo
    echo -e "${RED}Error : No target provided - Exiting ..${RESET}"
    exit 1
fi

FILENAME="${TARGET//./_}_NATScan"
OUTPUT_FILE="$OUTPUT_DIR/${FILENAME}.md"

if [ -f "$OUTPUT_FILE" ]; then
    read -r -p "Output file already exists , Overwrite ? (y/n) : " overwrite_choice
    case "$overwrite_choice" in
        [Yy]* ) ;;
        * ) echo "Exiting without overwrite !"; exit 1;;
    esac
fi

# ====== Stealth/Evasion Menu ======
echo
echo -e "${YELLOW}[+] Stealth Options ⬎ ${RESET}"
echo

echo "Select Stealth/Evasion Techniques to Use:"
echo "1. Random Delays"
echo "2. MAC Address Spoofing"
echo "3. Change IP (VPN/Tor/Anonsurf)"
echo "4. Use Stealthy Nmap Options (fragmentation, decoys, etc.)"
echo "5. Use Proxy/Tor"
echo "6. Timing Profile (Paranoid/Slow/Normal/Fast)"
echo "7. Enable ALL Stealth Techniques"
echo "0. None"
echo

read -r -p "Enter your choices (comma-separated, e.g. 1,2,4): " STEALTH_CHOICES
if [[ "$STEALTH_CHOICES" == *7* ]]; then
    STEALTH_ALL=true
fi

# ====== Scan Definitions ======
declare -A scan0=([group]="Host Discovery" [desc]="ARP Ping Scan" [cmd]="nmap -sn -PR")
declare -A scan1=([group]="Host Discovery" [desc]="UDP Ping Scan" [cmd]="sudo nmap -sn -PU")
declare -A scan2=([group]="Host Discovery" [desc]="ICMP ECHO Ping Scan" [cmd]="sudo nmap -sn -PE")
declare -A scan3=([group]="Host Discovery" [desc]="ICMP Timestamp Ping Scan" [cmd]="sudo nmap -sn -PP")
declare -A scan4=([group]="Host Discovery" [desc]="ICMP Address Mask Ping Scan" [cmd]="nmap -sn -PM")
declare -A scan5=([group]="Host Discovery" [desc]="TCP SYN Ping Scan" [cmd]="nmap -sn -PS")
declare -A scan6=([group]="Host Discovery" [desc]="TCP ACK Ping Scan" [cmd]="nmap -sn -PA")
declare -A scan7=([group]="Host Discovery" [desc]="IP Protocol Ping Scan" [cmd]="sudo nmap -sn -PO")
declare -A scan8=([group]="Host Discovery" [desc]="TCP ACK Ping Scan (Extended)" [cmd]="nmap -sn -PA 80,443,22")
declare -A scan9=([group]="Host Discovery" [desc]="Combined Probes (ICMP, TCP, UDP, IP)" [cmd]="sudo nmap -sn -PE -PP -PM -PS21,22,23,25,80,443,3389 -PA21,22,23,25,80,443,3389 -PU53,67,123,161 -PO1,2,4")
declare -A scan10=([group]="Host Discovery" [desc]="ARP Scan (Local Network)" [cmd]="sudo arp-scan -I")
# declare -A scan11=([group]="Host Discovery" [desc]="No Ping (Scan All Hosts)" [cmd]="nmap -Pn -p 80,443,22")
declare -A scan12=([group]="Host Discovery" [desc]="Fragmented & Decoy Scan" [cmd]="nmap -f -D RND:10 -sn")
declare -A scan13=([group]="Port & Service Discovery" [desc]="TCP Connect Scan" [cmd]="nmap -sT -vv")
declare -A scan14=([group]="Port & Service Discovery" [desc]="Stealth Scan (Half-Open)" [cmd]="nmap -sS -vv")
declare -A scan15=([group]="Port & Service Discovery" [desc]="Inverse TCP Flag Scan" [cmd]="nmap -sX -vv")
declare -A scan16=([group]="Port & Service Discovery" [desc]="TCP Maimon Scan" [cmd]="nmap -sM -vv")
declare -A scan17=([group]="Port & Service Discovery" [desc]="ACK Flag Probe Scan" [cmd]="nmap -sW -vv")
declare -A scan18=([group]="Port & Service Discovery" [desc]="IDLE/IPID Header Scan" [cmd]="nmap -Pn -vv -p- -sI")
declare -A scan19=([group]="Port & Service Discovery" [desc]="UDP Scan (Top 1000 Ports, Safe)" [cmd]="sudo nmap -sU --top-ports 1000 -vv")
declare -A scan20=([group]="Port & Service Discovery" [desc]="SCTP INIT Scan" [cmd]="nmap -sY -vv")
declare -A scan21=([group]="Port & Service Discovery" [desc]="SSDP and List Scan" [cmd]="nmap -sL -vv")
declare -A scan22=([group]="Port & Service Discovery" [desc]="IPv6 Scan" [cmd]="nmap -6 -vv")
declare -A scan23=([group]="Port & Service Discovery" [desc]="Service Version Discovery" [cmd]="nmap -sV -vv")
declare -A scan24=([group]="Port & Service Discovery" [desc]="Top 1000 UDP Ports Scan (Legacy)" [cmd]="nmap -sU --top-ports 1000")
declare -A scan25=([group]="Port & Service Discovery" [desc]="All TCP and UDP Ports Scan (Not Recommended)" [cmd]="nmap -sS -sU -p-")
declare -A scan26=([group]="Port & Service Discovery" [desc]="Aggressive Service Version Detection" [cmd]="nmap -sV -T5 --version-all")
declare -A scan27=([group]="Port & Service Discovery" [desc]="HTTP Banner Grab with NSE" [cmd]="nmap -sV --script=banner -p 80,443")
declare -A scan50=([group]="Port & Service Discovery" [desc]="Default NSE Scripts" [cmd]="nmap -sC")
declare -A scan51=([group]="Port & Service Discovery" [desc]="Aggressive Scan (OS, Version, Script, Traceroute)" [cmd]="nmap -A")
declare -A scan28=([group]="Advanced" [desc]="SYN/FIN Scanning using IP Fragments" [cmd]="nmap -sS -T4 -A -f -vv")
declare -A scan29=([group]="Advanced" [desc]="Source Port Manipulation" [cmd]="nmap -g 80")
declare -A scan30=([group]="Advanced" [desc]="IP Address Decoy Scan" [cmd]="nmap -D RND:10")
declare -A scan31=([group]="Advanced" [desc]="MAC Address Spoofing Scan" [cmd]="nmap -sT -Pn -vv --spoof-mac 0")
declare -A scan32=([group]="Advanced" [desc]="Randomizing Host Order and Sending Bad Checksums" [cmd]="nmap --randomize-hosts")
declare -A scan33=([group]="Advanced" [desc]="Bad checksum TCP, UDP, SCTP" [cmd]="nmap --badsum")
declare -A scan34=([group]="Advanced" [desc]="Custom Packet Size" [cmd]="nmap --mtu 24")
declare -A scan35=([group]="Advanced" [desc]="Timing Obfuscation with Scan Delay" [cmd]="nmap -sS --scan-delay 500ms")
declare -A scan36=([group]="Advanced" [desc]="Custom Data Length Packets" [cmd]="nmap --data-length 50 -sS")
declare -A scan37=([group]="Advanced" [desc]="Proxy Scan" [cmd]="nmap --proxies http://127.0.0.1:8080")
declare -A scan38=([group]="Advanced" [desc]="Paranoid Timing Scan (Slow)" [cmd]="nmap -sS -T0")
declare -A scan39=([group]="Vulnerability" [desc]="Vulnerability Scan with NSE" [cmd]="nmap --script vuln")
declare -A scan40=([group]="Vulnerability" [desc]="Web Application Enumeration" [cmd]="nmap --script http-enum -p 80,443")
declare -A scan41=([group]="Vulnerability" [desc]="SSL/TLS Cipher Enumeration" [cmd]="nmap --script ssl-enum-ciphers -p 443")
declare -A scan42=([group]="OS Scanning" [desc]="OS Detection" [cmd]="nmap -O")
declare -A scan43=([group]="OS Scanning" [desc]="NSE smb-os-discovery Script" [cmd]="nmap -sC --script smb-os-discovery")
declare -A scan44=([group]="OS Scanning" [desc]="NSE Default Scripts" [cmd]="nmap -sC")
declare -A scan45=([group]="OS Scanning" [desc]="IPv6 OS Detection" [cmd]="nmap -6 -O")
declare -A scan46=([group]="OS Scanning" [desc]="HTTP Methods Enumeration" [cmd]="nmap --script http-methods -p 80,443")
declare -A scan47=([group]="Vulnerability" [desc]="Vulnerability Scan with NSE" [cmd]="nmap --script vuln")
declare -A scan48=([group]="Vulnerability" [desc]="Web Application Enumeration" [cmd]="nmap --script http-enum -p 80,443")
declare -A scan49=([group]="Vulnerability" [desc]="SSL/TLS Cipher Enumeration" [cmd]="nmap --script ssl-enum-ciphers -p 443")

SCANS=(
    scan0 scan1 scan2 scan3 scan4 scan5 scan6 scan7 scan8 scan9 scan10 scan11 scan12
    scan13 scan14 scan15 scan16 scan17 scan18 scan19 scan20 scan21 scan22 scan23 scan24 scan25 scan26 scan27
    scan50 scan51
    scan28 scan29 scan30 scan31 scan32 scan33 scan34 scan35 scan36 scan37 scan38
    scan39 scan40 scan41
    scan42 scan43 scan44 scan45 scan46
    scan47 scan48 scan49
)

# ====== Scan Execution Function ======
run_scan() {
    local description="$1"
    local group="$2"
    local cmdline="$3"
    local target="$4"
    local output_file="$5"

    # --- Stealth/Evasion ---
    random_delay
    spoof_mac
    change_ip
    setup_proxy
    set_timing_profile
    build_stealth_nmap_opts

    echo -e "\n\n# ${description}\n" >> "$output_file"

    # Handle ARP Scan (Local Network)
    if [[ "$description" == "ARP Scan (Local Network)" ]]; then
        local interface
        interface=$(ip route | grep default | awk '{print $5}' | head -n1)
        local full_cmd="$cmdline $interface $target"
        echo "$full_cmd" >> "$COMMAND_LOG"
        if ! eval "$full_cmd" >> "$output_file" 2>&1; then
            echo -e "${YELLOW}Warning: Scan '${description}' failed but continuing...${RESET}"
        fi
        return
    fi

    # Handle Idle/IPID Header Scan
    if [[ "$description" == "IDLE/IPID Header Scan" ]]; then
        read -p "Enter Zombie Host IP/Hostname for Idle Scan (or leave blank to skip): " ZOMBIE
        if [[ -z "$ZOMBIE" ]]; then
            echo "Skipping Idle Scan: No zombie host provided." | tee -a "$output_file"
            return
        fi
        local full_cmd="nmap -Pn -vv -p- -sI $ZOMBIE $target $NMAP_STEALTH_OPTS $NMAP_TIMING $NMAP_PROXY"
        echo "$full_cmd" >> "$COMMAND_LOG"
        if ! eval "$full_cmd" >> "$output_file" 2>&1; then
            echo -e "${YELLOW}Warning: Idle Scan failed but continuing...${RESET}" | tee -a "$output_file"
        fi
        return
    fi

    # Special handling for UDP scans
    if [[ "$description" == *"UDP Scan"* ]]; then
        echo -e "${YELLOW}[*] UDP scans are slow and may impact network connectivity. Proceed? (y/n)${RESET}"
        read -r udp_ok
        if [[ "$udp_ok" != "y" && "$udp_ok" != "Y" ]]; then
            echo -e "${YELLOW}Skipping UDP scan as per user request.${RESET}" | tee -a "$output_file"
            return
        fi
        echo -e "${YELLOW}[*] Running UDP scan. This may take several minutes...${RESET}"
    fi

    # All other scans
    if [[ "$group" != "Host Discovery" ]]; then
        local safe_desc
        safe_desc=$(echo "$description" | tr ' /' '__')
        local target_folder
        target_folder=$(echo "$target" | tr '[:upper:]' '[:lower:]')
        local scan_output_file="${XML_OUTPUT_DIR}/${target_folder}/${FILENAME}_${safe_desc}.xml"
        local scan_output_html="${HTML_OUTPUT_DIR}/${target_folder}/${FILENAME}_${safe_desc}.html"
        mkdir -p "${XML_OUTPUT_DIR}/${target_folder}"
        mkdir -p "${HTML_OUTPUT_DIR}/${target_folder}"

        local clean_cmd
        clean_cmd=$(echo "$cmdline" | sed -E 's/ -o[NXGA]? [^ ]+//g')
        local full_cmd="$clean_cmd $NMAP_STEALTH_OPTS $NMAP_TIMING $NMAP_PROXY -oX \"$scan_output_file\" $target"
        echo "$full_cmd" >> "$COMMAND_LOG"
        if ! eval "$full_cmd" >> /dev/null 2>&1; then
            echo -e "${YELLOW}Warning: Scan '${description}' failed but continuing...${RESET}" | tee -a "$output_file"
        else
            xsltproc "$scan_output_file" -o "$scan_output_html"
            echo -e "Output saved to [${scan_output_html}](./${scan_output_html})\n" >> "$output_file"
            printf "${CYAN}[ %s ]${RESET} - %s - ${GREEN}Done${RESET}\n\n" "$description" "$target"
        fi
    else
        local full_cmd="$cmdline $NMAP_STEALTH_OPTS $NMAP_TIMING $NMAP_PROXY $target"
        echo "$full_cmd" >> "$COMMAND_LOG"
        if ! eval "$full_cmd" >> "$output_file" 2>&1; then
            echo -e "${YELLOW}Warning: Scan '${description}' failed but continuing...${RESET}" | tee -a "$output_file"
        else
            printf "${CYAN}[ %s ]${RESET} - %s - ${GREEN}Done${RESET}\n\n" "$description" "$target"
        fi
    fi
}

# ====== Main Menu ======
echo
printf "${RESET}Full output will be saved to: %s${RESET}\n" "$OUTPUT_FILE"
echo

while true; do
    printf "${CYAN}Select Scan groups : ${RESET}\n"
    printf "1. Host Discovery Scans\n2. Port & Service Discovery Scans\n3. Advanced Scanning Techniques\n4. OS Scanning\n5. Run All Scans\n6. Custom (select individual scans)\n0. Exit\n"
    echo
    read -r -p "Enter your choices (0-6) : " choices
    echo

    if [ "$choices" = "0" ]; then
        printf "${RED}Exiting ..${RESET}\n\n"
        break
    fi

    if [[ "$choices" =~ 6 ]]; then
        checklist=()
        for idx in "${!SCANS[@]}"; do
            declare -n scan="${SCANS[$idx]}"
            checklist+=("$idx" "${scan[group]} - ${scan[desc]}" "OFF")
        done

        selected=$(whiptail --separate-output --checklist "Select scans to run:" 25 100 20 \
            "${checklist[@]}" 3>&1 1>&2 2>&3)
        clear
        if [ -z "$selected" ]; then
            echo "No scans selected."
            continue
        fi
        for idx in $selected; do
            declare -n scan="${SCANS[$idx]}"
            echo -e "${CYAN}Running scan: ${scan[desc]}${RESET}"
            run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}" "$TARGET" "$OUTPUT_FILE"
        done

        echo
        printf "${GREEN}Scan Completed at : %s${RESET}\n" "$(date '+%d-%m-%Y %H:%M:%S')"
        printf "${GREEN}Full output saved in : %s${RESET}\n" "$OUTPUT_FILE"
        echo
        printf "${CYAN}Network scanning automation completed for : %s${RESET}\n" "$TARGET"
        echo
        continue
    fi

    for choice in $choices; do
        case $choice in
            1)
                for idx in "${!SCANS[@]}"; do
                    declare -n scan="${SCANS[$idx]}"
                    if [[ "${scan[group]}" == "Host Discovery" ]]; then
                        echo -e "${CYAN}Running scan: ${scan[desc]}${RESET}"
                        run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}" "$TARGET" "$OUTPUT_FILE"
                    fi
                done
                ;;
            2)
                for idx in "${!SCANS[@]}"; do
                    declare -n scan="${SCANS[$idx]}"
                    if [[ "${scan[group]}" == "Port & Service Discovery" ]]; then
                        echo -e "${CYAN}Running scan: ${scan[desc]}${RESET}"
                        run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}" "$TARGET" "$OUTPUT_FILE"
                    fi
                done
                ;;
            3)
                for idx in "${!SCANS[@]}"; do
                    declare -n scan="${SCANS[$idx]}"
                    if [[ "${scan[group]}" == "Advanced" || "${scan[group]}" == "Vulnerability" ]]; then
                        echo -e "${CYAN}Running scan: ${scan[desc]}${RESET}"
                        run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}" "$TARGET" "$OUTPUT_FILE"
                    fi
                done
                ;;
            4)
                for idx in "${!SCANS[@]}"; do
                    declare -n scan="${SCANS[$idx]}"
                    if [[ "${scan[group]}" == "OS Scanning" ]]; then
                        echo -e "${CYAN}Running scan: ${scan[desc]}${RESET}"
                        run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}" "$TARGET" "$OUTPUT_FILE"
                    fi
                done
                ;;
            5)
                for idx in "${!SCANS[@]}"; do
                    declare -n scan="${SCANS[$idx]}"
                    echo -e "${CYAN}Running scan: ${scan[desc]}${RESET}"
                    run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}" "$TARGET" "$OUTPUT_FILE"
                done
                ;;
            *)
                echo -e "${RED}Invalid choice ! $choice${RESET}"
                ;;
        esac
    done

    echo
    printf "${GREEN}Scan Completed at : %s${RESET}\n" "$(date '+%d-%m-%Y %H:%M:%S')"
    printf "${GREEN}Full output saved in : %s${RESET}\n" "$OUTPUT_FILE"
    echo
    printf "${CYAN}Network scanning automation completed for : %s${RESET}\n" "$TARGET"
    echo
done