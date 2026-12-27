#!/usr/bin/env bash
# Scanning/NATScan.sh

# Description   : Automated Network Scanning Script using Nmap
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 2.0
# Date          : 07-Aug-2024


set -euo pipefail
IFS=$'\n\t'

# List of required commands
REQUIRED_CMDS=(nmap xsltproc arp-scan)

# Detect package manager (supports apt, yum, dnf, pacman, zypper)
detect_package_manager() {
    if command -v apt-get >/dev/null 2>&1; then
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

# Install a package silently based on package manager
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

# Map commands to package names if different
get_package_name() {
    local cmd=$1
    case "$cmd" in
        xsltproc) echo "libxslt1.1" ;; # Debian/Ubuntu package name for xsltproc
        arp-scan) echo "arp-scan" ;;
        nmap) echo "nmap" ;;
        *) echo "$cmd" ;;
    esac
}

# Main dependency check and install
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

# Call dependency check silently at script start
check_and_install_dependencies >/dev/null 2>&1

# Color definitions
RED="\033[31m"
GREEN="\033[32m"
YELLOW="\033[33m"
BLUE="\033[34m"
PINK="\033[35m"
CYAN="\033[36m"
B_WHITE="\033[1;37m"
RESET="\033[0m"


# Ensure output directories exist
# OUTPUT_DIR="./Output"
OUTPUT_DIR="$HOME/Output"
XML_OUTPUT_DIR="$OUTPUT_DIR/Xml"
HTML_OUTPUT_DIR="$OUTPUT_DIR/Web_View"
mkdir -p "$XML_OUTPUT_DIR" "$HTML_OUTPUT_DIR"

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Function to run a scan command, save full output, and show filtered output or animation
run_scan() {
    local description="$1"
    local type="$2"
    shift 2

    # The last argument is always the output file
    local output_file="${@: -1}"
    # All arguments except the last are the command (as an array)
    local -a cmd=( "${@:1:$(($#-1))}" )

    # Prepare output file section header in markdown format
    echo -e "\n\n# ${description}\n" >> "$output_file"

    if [[ "$type" == *"Host Discovery"* ]]; then
        # Run the scan command safely as an array
        "${cmd[@]}" >> "$output_file" 2>&1
        local status=$?
        if [ $status -ne 0 ]; then
            printf "${RED}%s - Error while scanning! ${RESET}\n\n" "$(date '+%d-%m-%Y %H:%M:%S')"
            return $status
        fi

        # Filter output for terminal display (unchanged)
        awk -v desc="$description" '
        /Nmap scan report for/ {
            host=$NF
            gsub(/[()]/, "", host)
            hosts[host]=1
            status[host]="Unknown"
        }
        /Host is up/ {
            status[host]="Up"
        }
        /Host seems down/ {
            status[host]="Down"
        }
        /filtered/ {
            if (status[host] != "Up" && status[host] != "Down") {
                status[host]="Blocked"
            }
        }
        END {
            for (h in hosts) {
                if (status[h] == "Up") {
                    printf "\033[36m[ %s ]\033[0m - %s - \033[32mUp\033[0m\n", desc, h
                } else if (status[h] == "Down") {
                    printf "\033[36m[ %s ]\033[0m - %s - \033[31mDown\033[0m\n", desc, h
                } else if (status[h] == "Blocked") {
                    printf "\033[36m[ %s ]\033[0m - %s - \033[33mBlocked\033[0m\n", desc, h
                } else {
                    printf "\033[36m[ %s ]\033[0m - %s - \033[33mUnknown { Refer %s }\033[0m\n", desc, h, "'"$output_file"'"
                }
            }
        }
        ' "$output_file"
        echo
    else
        # For other scan types, run nmap with output options to save to separate files in XML format
        local safe_desc=$(echo "$description" | tr ' /' '__')
        local target_folder=$(echo "$TARGET" | tr '[:upper:]' '[:lower:]')
        local scan_output_file="${XML_OUTPUT_DIR}/${target_folder}/${FILENAME}_${safe_desc}.xml"
        local scan_output_html="${HTML_OUTPUT_DIR}/${target_folder}/${FILENAME}_${safe_desc}.html"

        mkdir -p "${XML_OUTPUT_DIR}/${target_folder}"
        mkdir -p "${HTML_OUTPUT_DIR}/${target_folder}"

        echo -e "Output saved to [${scan_output_html}](./${scan_output_html})\n" >> "$output_file"

        # Remove any -oN/-oX/-oG/-oA options from the command array
        local -a cmd_no_output=()
        local skip=0
        for arg in "${cmd[@]}"; do
            if [[ $skip -eq 1 ]]; then
                skip=0
                continue
            fi
            case "$arg" in
                -oN|-oX|-oG|-oA)
                    skip=1
                    ;;
                *)
                    cmd_no_output+=( "$arg" )
                    ;;
            esac
        done

        # Add XML output option
        cmd_no_output+=( -oX "$scan_output_file" )

        # Run the scan command safely as an array
        "${cmd_no_output[@]}" >> /dev/null 2>&1
        local status=$?
        if [ $status -ne 0 ]; then
            printf "${RED}%s - Error while scanning! ${RESET}\n\n" "$(date '+%d-%m-%Y %H:%M:%S')"
            return $status
        fi

        # Convert XML output to HTML using xsltproc
        xsltproc "$scan_output_file" -o "$scan_output_html"

        printf "\033[36m[ %s ]\033[0m - %s - \033[32mDone\033[0m\n\n" "$description" "$TARGET"
    fi
}


# Functions for each scan group
host_discovery_scans() {
    printf "\n${YELLOW}[+] Host Discovery ${RESET} ⬎\n"
    echo

    # Add markdown header in full output file for Host Discovery group
    echo -e "\n\n# Host Discovery Scans\n" >> "$OUTPUT_FILE"

    # Standard and advanced Nmap host discovery scans
    run_scan "ARP Ping Scan" "Host Discovery" nmap -sn -PR "$TARGET" "$OUTPUT_FILE"
    run_scan "UDP Ping Scan" "Host Discovery" sudo nmap -sn -PU "$TARGET" "$OUTPUT_FILE"
    run_scan "ICMP ECHO Ping Scan" "Host Discovery" sudo nmap -sn -PE "$TARGET" "$OUTPUT_FILE"
    run_scan "ICMP Timestamp Ping Scan" "Host Discovery" sudo nmap -sn -PP "$TARGET" "$OUTPUT_FILE"
    run_scan "ICMP Address Mask Ping Scan" "Host Discovery" nmap -sn -PM "$TARGET" "$OUTPUT_FILE"
    run_scan "TCP SYN Ping Scan" "Host Discovery" nmap -sn -PS "$TARGET" "$OUTPUT_FILE"
    run_scan "TCP ACK Ping Scan" "Host Discovery" nmap -sn -PA "$TARGET" "$OUTPUT_FILE"
    run_scan "IP Protocol Ping Scan" "Host Discovery" sudo nmap -sn -PO "$TARGET" "$OUTPUT_FILE"
    run_scan "TCP ACK Ping Scan (Extended)" "Host Discovery" nmap -sn -PA '80,443,22' "$TARGET" "$OUTPUT_FILE"

    # Advanced: Combine multiple probes and ports to bypass strict firewalls
    run_scan "Combined Probes (ICMP, TCP, UDP, IP)" "Host Discovery" sudo nmap -sn -PE -PP -PM -PS21,22,23,25,80,443,3389 -PA21,22,23,25,80,443,3389 -PU53,67,123,161 -PO1,2,4 "$TARGET" "$OUTPUT_FILE"

    # Local network ARP scan (cannot be blocked by firewalls)
    INTERFACE=$(ip route | grep default | awk '{print $5}' | head -n1)
    run_scan "ARP Scan (Local Network)" "Host Discovery" sudo arp-scan -I "$INTERFACE" "$TARGET" "$OUTPUT_FILE"

    # Last resort: Skip host discovery, scan for open ports directly
    # run_scan "No Ping (Scan All Hosts)" "Host Discovery" nmap -Pn -p 80,443,22 "$TARGET" "$OUTPUT_FILE"

    # Evasion: Fragmented packets and decoy scan (may bypass some IDS/IPS, but often blocked)
    run_scan "Fragmented & Decoy Scan" "Host Discovery" nmap -f -D RND:10 -sn "$TARGET" "$OUTPUT_FILE"
}

port_service_discovery_scans() {
    printf "\n${YELLOW}[+] Port & Service Discovery ${RESET} ⬎\n"
    echo

    # Add section header in full output file for Port & Service Discovery group
    echo -e "\n\n# Port & Service Discovery Scans\n" >> "$OUTPUT_FILE"

    run_scan "TCP Connect Scan" "Port Service" nmap -sT -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "Stealth Scan (Half-Open)" "Port Service" nmap -sS -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "Inverse TCP Flag Scan" "Port Service" nmap -sX -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "TCP Maimon Scan" "Port Service" nmap -sM -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "ACK Flag Probe Scan" "Port Service" nmap -sW -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "IDLE/IPID Header Scan" "Port Service" nmap -Pn -vv -p- -sI "$TARGET" "$OUTPUT_FILE"
    run_scan "UDP Scan" "Port Service" nmap -sU -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "SCTP INIT Scan" "Port Service" nmap -sY -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "SSDP and List Scan" "Port Service" nmap -sL -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "IPv6 Scan" "Port Service" nmap -6 -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "Service Version Discovery" "Port Service" nmap -sV -vv "$TARGET" "$OUTPUT_FILE"

    # New commands

    run_scan "Top 1000 UDP Ports Scan" "Port Service" nmap -sU --top-ports 1000 "$TARGET" "$OUTPUT_FILE"
    run_scan "All TCP and UDP Ports Scan" "Port Service" nmap -sS -sU -p- "$TARGET" "$OUTPUT_FILE"
    run_scan "Aggressive Service Version Detection" "Port Service" nmap -sV -T5 --version-all "$TARGET" "$OUTPUT_FILE"
    run_scan "HTTP Banner Grab with NSE" "Port Service" nmap -sV --script=banner -p 80,443 "$TARGET" "$OUTPUT_FILE"


}

advanced_scanning_techniques() {
    echo -e "\n${YELLOW}[+] Advanced Scanning Techniques ${RESET} ⬎"
    echo

    # Add section header in full output file for Advanced Scanning Techniques group
    echo -e "\n\n# Advanced Scanning Techniques\n" >> "$OUTPUT_FILE"

    run_scan "SYN/FIN Scanning using IP Fragments" "Advanced" nmap -sS -T4 -A -f -vv "$TARGET" "$OUTPUT_FILE"
    run_scan "Source Port Manipulation" "Advanced" nmap -g 80 "$TARGET" "$OUTPUT_FILE"
    run_scan "IP Address Decoy Scan" "Advanced" nmap -D RND:10 "$TARGET" "$OUTPUT_FILE"
    run_scan "MAC Address Spoofing Scan" "Advanced" nmap -sT -Pn -vv --spoof-mac 0 "$TARGET" "$OUTPUT_FILE"
    run_scan "Randomizing Host Order and Sending Bad Checksums" "Advanced" nmap --randomize-hosts "$TARGET" "$OUTPUT_FILE"
    run_scan "Bad checksum TCP, UDP, SCTP" "Advanced" nmap --badsum "$TARGET" "$OUTPUT_FILE"
    run_scan "Custom Packet Size" "Advanced" nmap --mtu 24 "$TARGET" "$OUTPUT_FILE"

    # New commands

    run_scan "Timing Obfuscation with Scan Delay" "Advanced" nmap -sS --scan-delay 500ms "$TARGET" "$OUTPUT_FILE"
    run_scan "Custom Data Length Packets" "Advanced" nmap --data-length 50 -sS "$TARGET" "$OUTPUT_FILE"
    #run_scan "IPv6 Fragmentation Evasion" "Advanced" nmap -6 -f "$TARGET" "$OUTPUT_FILE"
    run_scan "Proxy Scan" "Advanced" nmap --proxies http://127.0.0.1:8080 "$TARGET" "$OUTPUT_FILE"
    run_scan "Paranoid Timing Scan (Slow)" "Advanced" nmap -sS -T0 "$TARGET" "$OUTPUT_FILE"

    # Advance Commands - Enumeration

    run_scan "Vulnerability Scan with NSE" "Vulnerability" nmap --script vuln "$TARGET" "$OUTPUT_FILE"
    run_scan "Web Application Enumeration" "Vulnerability" nmap --script http-enum -p 80,443 "$TARGET" "$OUTPUT_FILE"
    run_scan "SSL/TLS Cipher Enumeration" "Vulnerability" nmap --script ssl-enum-ciphers -p 443 "$TARGET" "$OUTPUT_FILE"

}

os_scanning() {
    echo -e "\n${YELLOW}[+] OS Scanning ${RESET} ⬎"
    echo

    # Add section header in full output file for OS Scanning group
    echo -e "\n\n# OS Scanning \n" >> "$OUTPUT_FILE"

    run_scan "OS Detection" "OS Detection" nmap -O "$TARGET" "$OUTPUT_FILE"
    run_scan "NSE smb-os-discovery Script" "OS Detection" nmap -sC --script smb-os-discovery "$TARGET" "$OUTPUT_FILE"
    run_scan "NSE Default Scripts" "OS Detection" nmap -sC "$TARGET" "$OUTPUT_FILE"
    run_scan "IPv6 OS Detection" "OS Detection" nmap -6 -O "$TARGET" "$OUTPUT_FILE"
    run_scan "HTTP Methods Enumeration" "OS Detection" nmap --script http-methods -p 80,443 "$TARGET" "$OUTPUT_FILE"
}

# Prompt for user input
echo
echo -e "\n${YELLOW}[+] Required Information ⬎ ${RESET}"
echo

read -r -p "Enter Target IP / Domain Name : " TARGET

if [ -z "$TARGET" ]; then
    echo
    echo -e "${RED}Error : No target provided - Exiting ..${RESET}"
    exit 1
fi

# Remove user input for filename, generate output filename using domain name with _NATScan.md postfix
FILENAME="${TARGET//./_}_NATScan"
OUTPUT_FILE="$OUTPUT_DIR/${FILENAME}.md"

# Check if output file exists and prompt for overwrite
if [ -f "$OUTPUT_FILE" ]; then
    read -r -p "Output file already exists , Overwrite ? (y/n) : " overwrite_choice
    case "$overwrite_choice" in
        [Yy]* ) ;;
        * ) echo "Exiting without overwrite !"; exit 1;;
    esac
fi

echo
printf "${RESET}Full output will be saved to: %s${RESET}\n" "$OUTPUT_FILE"
echo

while true; do
    # User selection menu for scan groups
    printf "${CYAN}Select Scan groups : ${RESET}\n"
    printf "1. Host Discovery Scans\n2. Port & Service Discovery Scans\n3. Advanced Scanning Techniques\n4. OS Scanning\n5. Run All Scans\n0. Exit\n"
    echo
    read -r -p "Enter your choices (0-5) : " choices
    echo

    if [ "$choices" = "0" ]; then
        printf "${RED}Exiting ..${RESET}\n\n"
        break
    fi

    # Run selected scan groups
    for choice in $choices; do
        case $choice in
            1) host_discovery_scans ;;
            2) port_service_discovery_scans ;;
            3) advanced_scanning_techniques ;;
            4) os_scanning ;;
            5)
                host_discovery_scans
                port_service_discovery_scans
                advanced_scanning_techniques
                os_scanning
                ;;
            *)
                echo -e "${RED}Invalid choice ! $choice${RESET}"
                ;;
        esac
    done

    # Print completion message and output file info after all scans
    echo
    printf "${GREEN}Scan Completed at : %s${RESET}\n" "$(date '+%d-%m-%Y %H:%M:%S')"
    printf "${GREEN}Full output saved in : %s${RESET}\n" "$OUTPUT_FILE"
    echo
    printf "${CYAN}Network scanning automation completed for : %s${RESET}\n" "$TARGET"
    echo
done