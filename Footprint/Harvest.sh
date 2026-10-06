#!/bin/bash
# Footprint/Harvest.sh

# Description   : Advanced Passive Intelligence Harvester combining direct OSINT APIs (crt.sh, AlienVault OTX, HackerTarget) and theHarvester into an aggregated, deduplicated reconnaissance report.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 2.0 (Direct OSINT API + Concurrent Batch Engine)
# Date          : 30-Sep-2026

# --- Color Definitions ---
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
MAGENTA="\e[35m"
RESET="\e[0m"

command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# --- Arguments & Validation ---
if [ "$#" -lt 2 ]; then
    echo -e "${RED}Usage: $0 <target_name> <target_domain>${RESET}"
    exit 1
fi

TARGET_NAME="$1"
TARGET_DOMAIN="$2"

SAFE_TARGET_NAME="${TARGET_NAME// /_}"
SAFE_TARGET_DOMAIN="${TARGET_DOMAIN// /_}"
OUTPUT_DIR="$HOME/Output"
mkdir -p "$OUTPUT_DIR"

TEMP_DIR=$(mktemp -d -t harvest-XXXXXX)
trap 'rm -rf "$TEMP_DIR"' EXIT

RAW_SUBDOMAINS="$TEMP_DIR/subdomains_raw.txt"
RAW_EMAILS="$TEMP_DIR/emails_raw.txt"
RAW_IPS="$TEMP_DIR/ips_raw.txt"
RAW_ASNS="$TEMP_DIR/asns_raw.txt"

touch "$RAW_SUBDOMAINS" "$RAW_EMAILS" "$RAW_IPS" "$RAW_ASNS"

echo
echo -e "${YELLOW}[+] Advanced Passive Data Harvesting ⬎ ${RESET}"
echo

# --- Level Selection Menu ---
echo -e "${CYAN}Choose harvesting depth:${RESET}"
echo "1. Fast Passive (Direct OSINT APIs + Top 5 Free theHarvester Sources)"
echo "2. Deep Passive (Direct OSINT APIs + Top 12 Comprehensive Sources)"
echo "3. Exhaustive Passive (Direct OSINT APIs + All theHarvester Engines)"
echo "0. Skip Harvesting"
echo
read -p "Enter your choice (0-3): " LEVEL_CHOICE

case $LEVEL_CHOICE in
    1)
        HARVESTER_BATCHES=(
            "bing,duckduckgo,yahoo"
            "hackertarget,otx"
        )
        ;;
    2)
        HARVESTER_BATCHES=(
            "anubis,baidu,bing,duckduckgo"
            "brave,censys,certspotter,crtsh"
            "hackertarget,otx,rapiddns,sitedossier"
        )
        ;;
    3)
        HARVESTER_BATCHES=(
            "anubis,baidu,bevigil,binaryedge,bing,bingapi"
            "bufferoverun,brave,censys,certspotter,criminalip,crtsh"
            "dnsdumpster,fullhunt,github-code,hackertarget,hunter,hunterhow"
            "intelx,netlas,onyphe,otx,pentesttools,projectdiscovery"
            "rapiddns,rocketreach,securityTrails,sitedossier,subdomaincenter"
            "subdomainfinderc99,threatminer,tomba,urlscan,virustotal,yahoo,zoomeye"
        )
        ;;
    0)
        echo -e "${RED}[*] Skipping the harvesting process...${RESET}"
        exit 0
        ;;
    *)
        echo -e "${RED}[!] Invalid selection. Defaulting to Level 1.${RESET}"
        HARVESTER_BATCHES=("bing,duckduckgo,yahoo,hackertarget,otx")
        ;;
esac

# =================================================================================================
# 0. FOUNDATIONAL NETWORK & DOMAIN INTELLIGENCE
# =================================================================================================
echo -e "${CYAN}[*] Compiling Network & Domain Intelligence...${RESET}"

INTEL_FILE="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_network_intel.txt"
{
    echo "========================================================="
    echo " FOUNDATIONAL NETWORK INTEL: $TARGET_DOMAIN"
    echo "========================================================="
    
    echo -e "\n[+] NAME SERVERS (NS) & MAIL EXCHANGES (MX)"
    echo "---------------------------------------------------------"
    echo "Name Servers:"
    dig +short NS "$TARGET_DOMAIN" || echo "No NS records found."
    echo -e "\nMail Exchanges:"
    dig +short MX "$TARGET_DOMAIN" || echo "No MX records found."

    echo -e "\n[+] APEX DOMAIN RESOLUTION & ASN ROUTING"
    echo "---------------------------------------------------------"
    APEX_IP=$(dig +short A "$TARGET_DOMAIN" | tail -n 1)
    if [ -n "$APEX_IP" ]; then
        echo "Apex IP: $APEX_IP"
        # Fetch ASN and Datacenter info using HackerTarget API
        curl -s -m 10 "https://api.hackertarget.com/aslookup/?q=$APEX_IP" | tr -d '"' | awk -F, '{print "ASN: "$1"\nISP/Datacenter: "$2"\nCountry: "$3}' || echo "ASN lookup failed."
    else
        echo "Apex IP could not be resolved."
    fi

    echo -e "\n[+] WHOIS RECORD SUMMARY"
    echo "---------------------------------------------------------"
    if command_exists whois; then
        whois "$TARGET_DOMAIN" | grep -iE "^(Registrar|Creation Date|Updated Date|Registrar Registration Expiration Date|Name Server):" | sort -u || echo "WHOIS parsing failed or blocked."
    else
        echo "WHOIS utility not installed."
    fi
    echo "========================================================="
} > "$INTEL_FILE"
echo -e "${GREEN}[+] Network Intel compiled and saved to ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_network_intel.txt${RESET}"


# =================================================================================================
# 1. DIRECT KEYLESS PASSIVE OSINT APIS (Zero-Touch Reconnaissance)
# =================================================================================================
echo
echo -e "${YELLOW}[+] Querying Direct Passive Intelligence Endpoints...${RESET}"

# A. Certificate Transparency Logs (crt.sh)
echo -e "${CYAN}[*] Fetching Certificate Transparency records (crt.sh)...${RESET}"
curl -s -m 20 "https://crt.sh/?q=%25.${TARGET_DOMAIN}&output=json" 2>/dev/null | \
    jq -r '.[].name_value' 2>/dev/null | \
    sed 's/\*\.//g' | tr '[:upper:]' '[:lower:]' | \
    grep -i "\.${TARGET_DOMAIN}$" >> "$RAW_SUBDOMAINS"

# B. HackerTarget Host Search (Passive DNS A-Records)
echo -e "${CYAN}[*] Fetching Passive DNS records (HackerTarget)...${RESET}"
HT_OUTPUT=$(curl -s -m 15 "https://api.hackertarget.com/hostsearch/?q=${TARGET_DOMAIN}" 2>/dev/null)
if [[ -n "$HT_OUTPUT" && "$HT_OUTPUT" != *"error"* && "$HT_OUTPUT" != *"No records"* ]]; then
    echo "$HT_OUTPUT" | awk -F, '{print $1}' | tr '[:upper:]' '[:lower:]' | grep -i "\.${TARGET_DOMAIN}$" >> "$RAW_SUBDOMAINS"
    echo "$HT_OUTPUT" | awk -F, '{print $2}' | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' >> "$RAW_IPS"
fi

# C. AlienVault OTX Passive DNS Indicator API
echo -e "${CYAN}[*] Querying AlienVault OTX Passive DNS Database...${RESET}"
OTX_DATA=$(curl -s -m 20 "https://otx.alienvault.com/api/v1/indicators/domain/${TARGET_DOMAIN}/passive_dns" 2>/dev/null)
if [[ -n "$OTX_DATA" ]]; then
    echo "$OTX_DATA" | jq -r '.passive_dns[]?.hostname' 2>/dev/null | tr '[:upper:]' '[:lower:]' | grep -i "\.${TARGET_DOMAIN}$" >> "$RAW_SUBDOMAINS"
    echo "$OTX_DATA" | jq -r '.passive_dns[]?.address' 2>/dev/null | grep -E '^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$' >> "$RAW_IPS"
fi

# D. ThreatMiner Passive DNS Query
echo -e "${CYAN}[*] Querying ThreatMiner OSINT Repository...${RESET}"
curl -s -m 15 "https://api.threatminer.org/v2/domain.php?q=${TARGET_DOMAIN}&rt=5" 2>/dev/null | \
    jq -r '.results[]?' 2>/dev/null | tr '[:upper:]' '[:lower:]' | grep -i "\.${TARGET_DOMAIN}$" >> "$RAW_SUBDOMAINS"

# F. Subdomain Enumeration using Subfinder (if installed)
echo -e "${CYAN}[*] Running Subfinder (Primary Passive DNS Engine)... ${RESET}"
if command_exists subfinder; then
    SUBFINDER_OUTPUT=$(subfinder -d "$TARGET_DOMAIN" -silent -all 2>/dev/null)
    if [ -n "$SUBFINDER_OUTPUT" ]; then
        COMBINED_SUBDOMAINS+="Subfinder:\n$SUBFINDER_OUTPUT"$'\n\n'
        SUBDOMAINS_FOUND=true
    fi
else
    echo -e "${RED}[!] Subfinder not installed. Skipping...${RESET}"
fi

# =================================================================================================
# 2. CONCURRENT THEHARVESTER EXECUTION
# =================================================================================================
if command_exists theHarvester; then
    echo
    echo -e "${YELLOW}[+] Executing theHarvester Concurrent Batches...${RESET}"
    
    for BATCH in "${HARVESTER_BATCHES[@]}"; do
        echo -e "${CYAN}[*] Running Engines:${BLUE}${BATCH}${RESET}"
        HARV_RAW=$(theHarvester -d "$TARGET_DOMAIN" -b "$BATCH" -l 500 2>/dev/null)
        
        # Extract Emails
        if [[ "$HARV_RAW" == *"Emails found:"* ]]; then
            echo "$HARV_RAW" | awk '/Emails found:/,/^[A-Z]/' | grep -E '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}' >> "$RAW_EMAILS"
        fi
        
        # Extract Hosts/Subdomains
        if [[ "$HARV_RAW" == *"Hosts found:"* ]]; then
            echo "$HARV_RAW" | awk '/Hosts found:/,/^[A-Z]/' | grep -i "\.${TARGET_DOMAIN}" | awk -F: '{print $1}' | tr '[:upper:]' '[:lower:]' >> "$RAW_SUBDOMAINS"
            # Extract associated IPs if present in the Hosts block
            echo "$HARV_RAW" | awk '/Hosts found:/,/^[A-Z]/' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' >> "$RAW_IPS"
        fi
        
        # Extract IPs
        if [[ "$HARV_RAW" == *"IPs found:"* ]]; then
            echo "$HARV_RAW" | awk '/IPs found:/,/^[A-Z]/' | grep -oE '[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+' >> "$RAW_IPS"
        fi
        
        # Extract ASNs
        if [[ "$HARV_RAW" == *"ASNS found:"* ]]; then
            echo "$HARV_RAW" | awk '/ASNS found:/,/^[A-Z]/' | grep -v "ASNS found:" | grep -v "^$" >> "$RAW_ASNS"
        fi
    done
else
    echo -e "${MAGENTA}[!] theHarvester is not installed. Relying strictly on Native Passive APIs.${RESET}"
fi

# =================================================================================================
# 3. DEDUPLICATION, ARTIFACT GENERATION & SUMMARY
# =================================================================================================
DEDUP_SUBDOMAINS=$(sort -u "$RAW_SUBDOMAINS" | sed '/^$/d')
DEDUP_EMAILS=$(sort -u "$RAW_EMAILS" | sed '/^$/d')
DEDUP_IPS=$(sort -u "$RAW_IPS" | sed '/^$/d')
DEDUP_ASNS=$(sort -u "$RAW_ASNS" | sed '/^$/d')

SUB_COUNT=$(wc -l < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt" 2>/dev/null || echo 0)
EMAIL_COUNT=$(wc -l < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt" 2>/dev/null || echo 0)
IP_COUNT=$(wc -l < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt" 2>/dev/null || echo 0)
# Ensure ASNs are counted safely
ASN_COUNT=$(wc -l < "$RAW_ASNS" 2>/dev/null || echo 0)

# Export clean .txt files for manual security analysis
# echo "$DEDUP_SUBDOMAINS" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
# echo "$DEDUP_EMAILS" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt"
# echo "$DEDUP_IPS" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt"

# Clean raw subdomains
CLEAN_RAW_SUBS="$TEMP_DIR/clean_raw_subs.txt"
sort -u "$RAW_SUBDOMAINS" | grep -i "\.${TARGET_DOMAIN}$" | tr '[:upper:]' '[:lower:]' > "$CLEAN_RAW_SUBS"

# Strict Subdomain-to-IP Resolution (dnsx)
if command_exists dnsx; then
    echo -e "${CYAN}[*] Actively resolving ${YELLOW}$(wc -l < "$CLEAN_RAW_SUBS")${CYAN} raw subdomains to verify live hosts...${RESET}"
    
    dnsx -l "$CLEAN_RAW_SUBS" -silent -a -resp -o "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_resolved_map.txt"
    if [ -f "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_resolved_map.txt" ]; then
        awk '{print $1}' "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_resolved_map.txt" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
        grep -oE '\[[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+\]' "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_resolved_map.txt" | tr -d '[]' >> "$RAW_IPS"
    else
        echo -e "${RED}[!] dnsx failed to output data. Using raw subdomains.${RESET}"
        cp "$CLEAN_RAW_SUBS" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
    fi
else
    echo -e "${RED}[!] dnsx not found. Falling back to passive unverified list.${RESET}"
    cp "$CLEAN_RAW_SUBS" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
fi

# Standard Deduplication for Emails and IPs
sort -u "$RAW_EMAILS" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt"
sort -u "$RAW_IPS" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt"


# Export Comprehensive Markdown Report
MD_FILE="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_harvested_data.md"
{
    echo "# Passive Intelligence Report: ${TARGET_NAME} (${TARGET_DOMAIN})"
    echo "Date: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Harvesting Depth Level: ${LEVEL_CHOICE}"
    echo
    echo "---"
    echo "## Metrics Summary"
    echo "- **Unique Subdomains Identified:** ${SUB_COUNT}"
    echo "- **Unique Email Addresses:** ${EMAIL_COUNT}"
    echo "- **Unique Public IP Addresses:** ${IP_COUNT}"
    echo "- **Autonomous System Numbers (ASNs):** ${ASN_COUNT}"
    echo
    echo "---"
    echo "## Subdomains Discovered (${SUB_COUNT})"
    if [ "$SUB_COUNT" -gt 0 ]; then
        echo '```text'
        echo "$DEDUP_SUBDOMAINS"
        echo '```'
    else
        echo "No subdomains discovered."
    fi
    echo
    echo "## Email Addresses Discovered (${EMAIL_COUNT})"
    if [ "$EMAIL_COUNT" -gt 0 ]; then
        echo '```text'
        echo "$DEDUP_EMAILS"
        echo '```'
    else
        echo "No email addresses discovered."
    fi
    echo
    echo "## Public IP Addresses Discovered (${IP_COUNT})"
    if [ "$IP_COUNT" -gt 0 ]; then
        echo '```text'
        echo "$DEDUP_IPS"
        echo '```'
    else
        echo "No IP addresses discovered."
    fi
    echo
    echo "## Autonomous System Numbers (${ASN_COUNT})"
    if [ "$ASN_COUNT" -gt 0 ]; then
        echo '```text'
        echo "$DEDUP_ASNS"
        echo '```'
    else
        echo "No ASNs mapped."
    fi
} > "$MD_FILE"


# =================================================================================================
# 4. DEEP IP INTELLIGENCE & GEOLOCATION
# =================================================================================================
echo -e "${CYAN}[*] Mapping Deep IP Intelligence via ipinfo.io...${RESET}"
IP_DOSSIER="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ip_dossier.md"

{
    echo "# Deep IP Intelligence: $TARGET_DOMAIN"
    echo "Date: $(date '+%Y-%m-%d %H:%M:%S')"
    echo
    echo "| IP Address | Organization / ISP | Location |"
    echo "|---|---|---|"
} > "$IP_DOSSIER"

# Limit to top 25 IPs to respect free-tier API rate limits without an API key
head -n 25 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt" | while read -r ip; do
    ip_data=$(curl -s -m 5 "https://ipinfo.io/$ip/json" 2>/dev/null)
    if [ -n "$ip_data" ]; then
        org=$(echo "$ip_data" | jq -r '.org // "Unknown"')
        city=$(echo "$ip_data" | jq -r '.city // "Unknown"')
        country=$(echo "$ip_data" | jq -r '.country // "Unknown"')
        
        echo "| $ip | $org | $city, $country |" >> "$IP_DOSSIER"
    fi
done
echo -e "${GREEN}[+] IP Intelligence mapped and saved to ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ip_dossier.md${RESET}"

# Terminal Output
echo
echo -e "${GREEN}[+] Passive Harvesting Complete for ${TARGET_DOMAIN}:${RESET}"
echo -e "    ${CYAN}Subdomains Extracted : ${GREEN}${SUB_COUNT}${RESET} (saved to ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt)"
echo -e "    ${CYAN}Emails Extracted     : ${GREEN}${EMAIL_COUNT}${RESET} (saved to ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt)"
echo -e "    ${CYAN}Public IPs Mapped    : ${GREEN}${IP_COUNT}${RESET} (saved to ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt)"
echo -e "    ${CYAN}Markdown Dossier     : ${GREEN}${MD_FILE}${RESET}"
echo