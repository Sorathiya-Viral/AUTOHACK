#!/bin/bash
# Footprint/WebOS.sh

# Description   : Advanced Passive Web, OS Fingerprinting, and Tech Stack analysis using httpx.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 3.0 (httpx Native Concurrency & JSON Parsing)
# Date          : 06-Oct-2026

RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
MAGENTA="\e[35m"
RESET="\e[0m"

if [ -z "$1" ]; then
    echo -e "${RED}Usage: $0 <domain_or_file>${RESET}"
    exit 1
fi

INPUT="$1"
OUTPUT_DIR="$HOME/Output"
TEMP_JSON=$(mktemp -t webos-XXXXXX.json)
trap 'rm -f "$TEMP_JSON"' EXIT

echo
echo -e "${YELLOW}[+] Initiating High-Fidelity Web & Tech Stack Fingerprinting... ⬎ ${RESET}"
echo

# Determine if input is a file or a single domain
if [ -f "$INPUT" ]; then
    TARGET_LIST="$INPUT"
    # Derive name for the dossier based on the input filename
    BASE_NAME=$(basename "$INPUT" _subdomains.txt)
    DOSSIER_FILE="$OUTPUT_DIR/${BASE_NAME}_webos_dossier.md"
else
    # Create a temporary file for a single domain
    TARGET_LIST=$(mktemp)
    echo "$INPUT" > "$TARGET_LIST"
    BASE_NAME="${INPUT// /_}"
    DOSSIER_FILE="$OUTPUT_DIR/${BASE_NAME}_webos_dossier.md"
    trap 'rm -f "$TARGET_LIST" "$TEMP_JSON"' EXIT
fi

# Dynamically locate the true httpx binary, avoiding the Python library collision
if [ -x "$HOME/go-workspace/bin/httpx" ]; then
    HTTPX_BIN="$HOME/go-workspace/bin/httpx"
elif command -v httpx >/dev/null 2>&1 && httpx -version 2>&1 | grep -iq "projectdiscovery"; then
    HTTPX_BIN=$(command -v httpx)
else
    echo -e "${RED}[!] ProjectDiscovery httpx binary not found. Run the master footprint script first.${RESET}"
    exit 1
fi

echo -e "${CYAN}[*] Probing endpoints and extracting web technologies...${RESET}\n"

# Run the correct httpx binary
"$HTTPX_BIN" -l "$TARGET_LIST" -silent -title -tech-detect -server -status-code -ip -cname -json -o "$TEMP_JSON" >/dev/null

# Initialize the Markdown Dossier
{
    echo "# Web Application & OS Fingerprint Dossier"
    echo "Date: $(date '+%Y-%m-%d %H:%M:%S')"
    echo
    echo "| URL | Status | IP Address | Server/Tech Stack | OS Guess | Title |"
    echo "|---|---|---|---|---|---|"
} > "$DOSSIER_FILE"

# Parse the JSON output cleanly
jq -c '.' "$TEMP_JSON" | while read -r line; do
    url=$(echo "$line" | jq -r '.url // empty')
    ip=$(echo "$line" | jq -r '.a[0] // "No IP"')
    title=$(echo "$line" | jq -r '.title // "No Title"')
    server=$(echo "$line" | jq -r '.webserver // empty')
    tech=$(echo "$line" | jq -r '.tech | join(", ") // empty')
    status=$(echo "$line" | jq -r '.status_code // 0')

    # Heuristics for OS Guessing
    os_guess="Unknown/Inconclusive"
    combined_tech="$server $tech"
    
    if echo "$combined_tech" | grep -iq "IIS\|ASP.NET\|Win32"; then
        os_guess="Windows Server"
    elif echo "$combined_tech" | grep -iq "Ubuntu"; then
        os_guess="Linux (Ubuntu)"
    elif echo "$combined_tech" | grep -iq "Debian"; then
        os_guess="Linux (Debian)"
    elif echo "$combined_tech" | grep -iq "CentOS\|RedHat"; then
        os_guess="Linux (RedHat/CentOS)"
    elif echo "$combined_tech" | grep -iq "Apache\|Nginx\|litespeed"; then
        os_guess="Linux/Unix (Inferred via Stack)"
    fi

    # WAF & Cloud CDN Interception Overrides
    if echo "$combined_tech" | grep -iq "cloudflare"; then
        os_guess="Cloudflare WAF / CDN (Origin Hidden)"
    elif echo "$combined_tech" | grep -iq "AmazonS3\|AWS"; then
        os_guess="AWS Cloud Infrastructure"
    elif echo "$combined_tech" | grep -iq "Akamai"; then
        os_guess="Akamai CDN"
    fi

    # Format Terminal Tree Output
    echo -e "${CYAN}Target:${RESET} ${GREEN}${url}${RESET} [${YELLOW}${status}${RESET}]"
    echo -e "  ├── ${MAGENTA}IP Address:${RESET} $ip"
    [[ "$title" != "No Title" ]] && echo -e "  ├── ${MAGENTA}Page Title:${RESET} $title"
    [[ -n "$server" ]]           && echo -e "  ├── ${MAGENTA}Web Server:${RESET} $server"
    [[ -n "$tech" ]]             && echo -e "  ├── ${MAGENTA}Tech Stack:${RESET} $tech"
    echo -e "  └── ${YELLOW}Passive OS Guess:${RESET} ${os_guess}\n"

    # Append to Markdown Dossier
    clean_tech=$(echo "$combined_tech" | sed 's/|/ /g')
    clean_title=$(echo "$title" | sed 's/|/ /g')
    echo "| $url | $status | $ip | $clean_tech | $os_guess | $clean_title |" >> "$DOSSIER_FILE"
done

echo -e "${GREEN}[+] Passive Web OS & Technology Fingerprinting Complete.${RESET}"
echo -e "${CYAN}[*] Full dossier saved to: ${DOSSIER_FILE}${RESET}\n"