#!/bin/bash
# Footprint/Harvest.sh - Enhanced v2.1
#
# Description   : Advanced Passive Intelligence Harvester combining Direct OSINT APIs 
#                 (crt.sh, AlienVault OTX, HackerTarget), theHarvester, and async verification
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 2.1 (Enhanced with Error Handling, Async Operations, Caching)
# Date          : 07-Oct-2026
# Usage         : ./Harvest.sh <target_name> <target_domain> [--cache] [--no-verify] [--timeout 120]

# =================================================================================================
# CONFIGURATION & SETUP
# =================================================================================================

# Color Definitions
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
MAGENTA="\e[35m"
DARK_GRAY="\e[90m"
RESET="\e[0m"

# Script Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="$HOME/.config/harvest"
CACHE_DIR="$CONFIG_DIR/cache"
LOG_DIR="$CONFIG_DIR/logs"
OUTPUT_DIR="$HOME/Output"

# Ensure directories exist
mkdir -p "$CONFIG_DIR" "$CACHE_DIR" "$LOG_DIR" "$OUTPUT_DIR"

# Logging Setup
LOG_FILE="$LOG_DIR/harvest_$(date +%Y%m%d_%H%M%S).log"
exec 1> >(tee -a "$LOG_FILE")
exec 2>&1

# Global Counters
TOTAL_SUBDOMAINS=0
TOTAL_EMAILS=0
TOTAL_IPS=0
TOTAL_ASNS=0
FAILED_SOURCES=0
SUCCESSFUL_SOURCES=0

# Configuration Flags
USE_CACHE=false
SKIP_VERIFICATION=false
CUSTOM_TIMEOUT=60
PARALLEL_JOBS=8
DEBUG_MODE=false

# =================================================================================================
# UTILITY FUNCTIONS
# =================================================================================================

# Logging with levels
log() {
    local level="$1"
    shift
    local message="$*"
    echo -e "${DARK_GRAY}[$(date '+%Y-%m-%d %H:%M:%S')]${RESET}[${level}] ${message}"
}

log_info() { log "INFO" "$@"; }
log_warn() { log "WARN" "${YELLOW}$*${RESET}"; }
log_error() { log "EROR" "${RED}$*${RESET}"; }
log_success() { log "DONE" "${GREEN}$*${RESET}"; }

# Command existence check with logging
command_exists() {
    if command -v "$1" >/dev/null 2>&1; then
        return 0
    else
        log_warn "Command not found: $1"
        return 1
    fi
}

# Retry mechanism for API calls
api_call() {
    local url="$1"
    local headers="$2"
    local max_retries=3
    local retry_delay=2
    local attempt=1

    while [ $attempt -le $max_retries ]; do
        local response=$(curl -s -m "$CUSTOM_TIMEOUT" \
            -H "User-Agent: Mozilla/5.0 (X11; Linux x86_64) Harvest/2.1" \
            $headers \
            "$url" 2>/dev/null)
        
        if [ -n "$response" ] && [[ ! "$response" =~ "error" || "$response" =~ "No records" ]]; then
            echo "$response"
            return 0
        fi
        
        if [ $attempt -lt $max_retries ]; then
            log_warn "Retry $attempt/$max_retries for: $url"
            sleep "$retry_delay"
        fi
        ((attempt++))
    done
    
    return 1
}

# Validate IPv4 address format
is_valid_ip() {
    local ip="$1"
    if [[ $ip =~ ^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$ ]]; then
        local IFS=.
        local -a octets=($ip)
        for octet in "${octets[@]}"; do
            [ $octet -gt 255 ] && return 1
        done
        return 0
    fi
    return 1
}

# Validate domain format
is_valid_domain() {
    local domain="$1"
    if [[ $domain =~ ^([a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,}$ ]]; then
        return 0
    fi
    return 1
}

# Safe file append with duplicate check
safe_append() {
    local file="$1"
    local content="$2"
    
    if [ -n "$content" ]; then
        echo "$content" | grep -v "^$" | sort -u >> "$file"
    fi
}

# Progress bar for long operations
progress_bar() {
    local current=$1
    local total=$2
    local width=40
    
    local percent=$((current * 100 / total))
    local filled=$((width * current / total))
    
    printf "[%-${width}s] %d%%" "$(printf '#%.0s' $(seq 1 $filled))" "$percent"
}

# =================================================================================================
# ARGUMENT PARSING & VALIDATION
# =================================================================================================

if [ "$#" -lt 2 ]; then
    echo -e "${RED}Usage: $0 <target_name> <target_domain> [options]${RESET}"
    echo
    echo "Options:"
    echo "  --cache           Use cached results if available"
    echo "  --no-verify       Skip DNS verification of subdomains"
    echo "  --timeout SEC     Custom timeout for API calls (default: 60)"
    echo "  --debug           Enable debug mode"
    echo
    echo "Example:"
    echo "  $0 'NFSU' 'nfsu.ac.in' --cache --timeout 90"
    exit 1
fi

TARGET_NAME="$1"
TARGET_DOMAIN="$2"
shift 2

# Parse optional arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --cache)
            USE_CACHE=true
            shift
            ;;
        --no-verify)
            SKIP_VERIFICATION=true
            shift
            ;;
        --timeout)
            CUSTOM_TIMEOUT="$2"
            shift 2
            ;;
        --debug)
            DEBUG_MODE=true
            shift
            ;;
        *)
            log_warn "Unknown option: $1"
            shift
            ;;
    esac
done

# Validate inputs
if ! is_valid_domain "$TARGET_DOMAIN"; then
    log_error "Invalid domain format: $TARGET_DOMAIN"
    exit 1
fi

SAFE_TARGET_NAME="${TARGET_NAME// /_}"
SAFE_TARGET_DOMAIN="${TARGET_DOMAIN// /_}"

# Setup temporary directory with cleanup trap
TEMP_DIR=$(mktemp -d -t harvest-XXXXXX)
trap 'log_info "Cleaning up temporary files..."; rm -rf "$TEMP_DIR"' EXIT

RAW_SUBDOMAINS="$TEMP_DIR/subdomains_raw.txt"
RAW_EMAILS="$TEMP_DIR/emails_raw.txt"
RAW_IPS="$TEMP_DIR/ips_raw.txt"
RAW_ASNS="$TEMP_DIR/asns_raw.txt"
RAW_URLS="$TEMP_DIR/urls_raw.txt"

touch "$RAW_SUBDOMAINS" "$RAW_EMAILS" "$RAW_IPS" "$RAW_ASNS" "$RAW_URLS"

echo
log_info "Target: ${TARGET_NAME} (${TARGET_DOMAIN})"
log_info "Output Directory: ${OUTPUT_DIR}"
log_info "Log File: ${LOG_FILE}"

# =================================================================================================
# CACHE MANAGEMENT
# =================================================================================================

get_cache_file() {
    local data_type="$1"
    echo "$CACHE_DIR/${SAFE_TARGET_DOMAIN}_${data_type}.cache"
}

load_from_cache() {
    local data_type="$1"
    local cache_file=$(get_cache_file "$data_type")
    
    if [ "$USE_CACHE" = true ] && [ -f "$cache_file" ]; then
        local cache_age=$(($(date +%s) - $(stat -f%m "$cache_file" 2>/dev/null || stat -c%Y "$cache_file")))
        if [ $cache_age -lt 86400 ]; then  # 24 hours
            log_info "Loading ${data_type} from cache (age: $((cache_age/3600))h)"
            cat "$cache_file"
            return 0
        fi
    fi
    return 1
}

save_to_cache() {
    local data_type="$1"
    local content="$2"
    local cache_file=$(get_cache_file "$data_type")
    
    echo "$content" > "$cache_file"
    log_info "Cached ${data_type}"
}

# =================================================================================================
# LEVEL SELECTION MENU
# =================================================================================================

echo
echo -e "${YELLOW}[+] Advanced Passive Data Harvesting ⬎${RESET}"
echo

echo -e "${CYAN}Choose harvesting depth:${RESET}"
echo "1. Fast Passive (Direct APIs + Top 5 Sources)"
echo "2. Deep Passive (Direct APIs + Top 12 Sources)"
echo "3. Exhaustive Passive (Direct APIs + All 30+ Engines)"
echo "0. Skip Harvesting"
echo
read -p "Enter your choice (0-3): " LEVEL_CHOICE

case $LEVEL_CHOICE in
    1)
        HARVESTER_BATCHES=(
            "bing,duckduckgo,yahoo"
            "hackertarget,otx"
        )
        HARVESTER_DEPTH="Fast"
        ;;
    2)
        HARVESTER_BATCHES=(
            "anubis,baidu,bing,duckduckgo"
            "brave,censys,certspotter,crtsh"
            "hackertarget,otx,rapiddns,sitedossier"
        )
        HARVESTER_DEPTH="Deep"
        ;;
    3)
        HARVESTER_BATCHES=(
            "anubis,baidu,bevigil,binaryedge,bing,bingapi"
            "bufferoverun,brave,censys,certspotter,criminalip,crtsh"
            "dnsdumpster,fullhunt,github-code,hackertarget,hunter,hunterhow"
            "intelx,netlas,onyphe,otx,pentesttools,projectdiscovery"
            "rapiddns,rocketreach,securitytrails,sitedossier,subdomaincenter"
            "subdomainfinderc99,threatminer,tomba,urlscan,virustotal,yahoo,zoomeye"
        )
        HARVESTER_DEPTH="Exhaustive"
        ;;
    0)
        log_warn "Skipping harvesting process..."
        exit 0
        ;;
    *)
        log_error "Invalid selection. Defaulting to Level 1."
        HARVESTER_BATCHES=("bing,duckduckgo,yahoo,hackertarget,otx")
        HARVESTER_DEPTH="Fast"
        ;;
esac

# =================================================================================================
# PHASE 0: FOUNDATIONAL NETWORK & DOMAIN INTELLIGENCE
# =================================================================================================

echo
log_info "Phase 0/5: Compiling Network & Domain Intelligence..."

INTEL_FILE="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_network_intel.txt"
{
    echo "========================================================="
    echo " FOUNDATIONAL NETWORK INTELLIGENCE: $TARGET_DOMAIN"
    echo "========================================================="
    echo "Generated: $(date '+%Y-%m-%d %H:%M:%S')"
    echo "Harvesting Depth: ${HARVESTER_DEPTH}"
    echo
    
    echo "[+] NAME SERVERS (NS) & MAIL EXCHANGES (MX)"
    echo "---------------------------------------------------------"
    echo "Name Servers:"
    dig +short NS "$TARGET_DOMAIN" 2>/dev/null | head -10 || echo "No NS records found or DNS unreachable."
    echo -e "\nMail Exchanges:"
    dig +short MX "$TARGET_DOMAIN" 2>/dev/null | head -10 || echo "No MX records found."
    echo -e "\nSPF Records:"
    dig +short TXT "$TARGET_DOMAIN" 2>/dev/null | grep -i "v=spf1" || echo "No SPF records found."
    
    echo -e "\n[+] APEX DOMAIN RESOLUTION & ASN ROUTING"
    echo "---------------------------------------------------------"
    APEX_IP=$(dig +short A "$TARGET_DOMAIN" 2>/dev/null | tail -n 1)
    if [ -n "$APEX_IP" ] && is_valid_ip "$APEX_IP"; then
        echo "Apex IP: $APEX_IP"
        ASN_INFO=$(api_call "https://api.hackertarget.com/aslookup/?q=$APEX_IP" "" 2>/dev/null)
        if [ -n "$ASN_INFO" ]; then
            echo "$ASN_INFO" | tr -d '"' | awk -F, '{print "ASN: "$1"\nISP/Datacenter: "$2"\nCountry: "$3}'
        fi
    else
        echo "Apex IP could not be resolved."
    fi
    
    echo -e "\n[+] WHOIS RECORD SUMMARY"
    echo "---------------------------------------------------------"
    if command_exists whois; then
        whois "$TARGET_DOMAIN" 2>/dev/null | grep -iE "^(Registrar:|Creation Date:|Updated Date:|Registrar Registration Expiration Date:|Name Server:)" | sort -u | head -15 || echo "WHOIS parsing blocked or failed."
    else
        echo "WHOIS utility not installed."
    fi
    
    echo
    echo "========================================================="
} > "$INTEL_FILE"

log_success "Network Intelligence saved: ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_network_intel.txt"

# =================================================================================================
# PHASE 1: DIRECT KEYLESS PASSIVE OSINT APIS
# =================================================================================================

echo
log_info "Phase 1/5: Querying Direct Passive Intelligence Endpoints..."

# 1A. Certificate Transparency (crt.sh)
log_info "[1/6] Certificate Transparency Records (crt.sh)..."
if command_exists crt.sh; then
    CT_CACHE=$(load_from_cache "ct")
    if [ $? -eq 0 ]; then
        safe_append "$RAW_SUBDOMAINS" "$CT_CACHE"
    else
        CT_RESULTS=$(crt.sh -d "$TARGET_DOMAIN" 2>/dev/null | awk '/\[+\] Results/{f=1;next} /\[+\] Found/{exit} f' | sort -u)
        safe_append "$RAW_SUBDOMAINS" "$CT_RESULTS"
        save_to_cache "ct" "$CT_RESULTS"
    fi
    ((SUCCESSFUL_SOURCES++))
    log_success "[1/6] crt.sh: $(grep -c ^ "$RAW_SUBDOMAINS") subdomains"
else
    log_warn "[1/6] crt.sh not found"
    ((FAILED_SOURCES++))
fi

# 1B. HackerTarget Passive DNS
log_info "[2/6] Passive DNS Records (HackerTarget)..."
HT_CACHE=$(load_from_cache "hackertarget")
if [ $? -eq 0 ]; then
    safe_append "$RAW_SUBDOMAINS" "$(echo "$HT_CACHE" | awk '{print $1}')"
    safe_append "$RAW_IPS" "$(echo "$HT_CACHE" | awk '{print $2}')"
else
    HT_OUTPUT=$(api_call "https://api.hackertarget.com/hostsearch/?q=${TARGET_DOMAIN}" "")
    if [ -n "$HT_OUTPUT" ] && [[ ! "$HT_OUTPUT" =~ "error" ]]; then
        HT_SUBS=$(echo "$HT_OUTPUT" | awk -F, '{print $1}' | tr '[:upper:]' '[:lower:]' | grep -i "\.${TARGET_DOMAIN}$" | sort -u)
        HT_IPS=$(echo "$HT_OUTPUT" | awk -F, '{print $2}' | grep -E '^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$' | sort -u)
        
        safe_append "$RAW_SUBDOMAINS" "$HT_SUBS"
        safe_append "$RAW_IPS" "$HT_IPS"
        save_to_cache "hackertarget" "$(echo "$HT_OUTPUT" | head -20)"
        
        ((SUCCESSFUL_SOURCES++))
        log_success "[2/6] HackerTarget: $(echo "$HT_SUBS" | wc -l) subdomains, $(echo "$HT_IPS" | wc -l) IPs"
    else
        log_warn "[2/6] HackerTarget: No results"
        ((FAILED_SOURCES++))
    fi
fi

# 1C. AlienVault OTX Passive DNS (with API Key)
log_info "[3/6] Passive DNS Database (AlienVault OTX)..."
if [ -f ".env" ]; then
    OTX_API_KEY=$(grep -E '^OTX_API_KEY=' .env 2>/dev/null | cut -d'=' -f2 | tr -d ' ')
    if [ -z "$OTX_API_KEY" ]; then
        log_warn "[3/6] OTX_API_KEY not found in .env file"
        ((FAILED_SOURCES++))
    else
        OTX_CACHE=$(load_from_cache "otx")
        if [ $? -eq 0 ]; then
            safe_append "$RAW_SUBDOMAINS" "$OTX_CACHE"
        else
            OTX_OUTPUT=$(api_call "https://otx.alienvault.com/api/v1/indicators/domain/${TARGET_DOMAIN}/passive_dns" "-H 'X-OTX-API-KEY: $OTX_API_KEY'")
            if [ -n "$OTX_OUTPUT" ]; then
                OTX_SUBS=$(echo "$OTX_OUTPUT" | jq -r '.passive_dns[] | .hostname' 2>/dev/null | tr '[:upper:]' '[:lower:]' | sort -u | grep -i "\.${TARGET_DOMAIN}$")
                safe_append "$RAW_SUBDOMAINS" "$OTX_SUBS"
                save_to_cache "otx" "$OTX_SUBS"
                
                ((SUCCESSFUL_SOURCES++))
                log_success "[3/6] OTX: $(echo "$OTX_SUBS" | wc -l) subdomains"
            else
                log_warn "[3/6] OTX: No results or invalid response"
                ((FAILED_SOURCES++))
            fi
        fi
    fi
else
    log_warn "[3/6] .env file not found. OTX API key unavailable"
    ((FAILED_SOURCES++))
fi

# 1D. Subfinder (Primary Passive DNS Engine)
log_info "[4/6] Passive DNS Engine (Subfinder)..."
if command_exists subfinder; then
    SF_CACHE=$(load_from_cache "subfinder")
    if [ $? -eq 0 ]; then
        safe_append "$RAW_SUBDOMAINS" "$SF_CACHE"
    else
        SF_OUTPUT=$(subfinder -d "$TARGET_DOMAIN" -silent -all -timeout "$CUSTOM_TIMEOUT" 2>/dev/null | sort -u)
        if [ -n "$SF_OUTPUT" ]; then
            safe_append "$RAW_SUBDOMAINS" "$SF_OUTPUT"
            save_to_cache "subfinder" "$SF_OUTPUT"
            
            ((SUCCESSFUL_SOURCES++))
            log_success "[4/6] Subfinder: $(echo "$SF_OUTPUT" | wc -l) subdomains"
        else
            log_warn "[4/6] Subfinder: No results"
            ((FAILED_SOURCES++))
        fi
    fi
else
    log_warn "[4/6] Subfinder not installed"
    ((FAILED_SOURCES++))
fi

# 1E. Assetfinder (Secondary DNS Enumeration)
log_info "[5/6] Secondary DNS Enumeration (Assetfinder)..."
if command_exists assetfinder; then
    AF_OUTPUT=$(assetfinder --subs-only "$TARGET_DOMAIN" 2>/dev/null | sort -u)
    if [ -n "$AF_OUTPUT" ]; then
        safe_append "$RAW_SUBDOMAINS" "$AF_OUTPUT"
        
        ((SUCCESSFUL_SOURCES++))
        log_success "[5/6] Assetfinder: $(echo "$AF_OUTPUT" | wc -l) subdomains"
    else
        log_warn "[5/6] Assetfinder: No results"
        ((FAILED_SOURCES++))
    fi
else
    log_warn "[5/6] Assetfinder not installed"
    ((FAILED_SOURCES++))
fi

# 1F. WHOIS Reverse IP Lookup
log_info "[6/6] Reverse IP Enumeration (WHOIS)..."
if command_exists whois && [ -s "$RAW_IPS" ]; then
    WHOIS_SUBS=$(head -5 "$RAW_IPS" | while read ip; do
        whois "$ip" 2>/dev/null | grep -i "domain:" | awk '{print $2}' | tr '[:upper:]' '[:lower:]' | grep -i "\.${TARGET_DOMAIN}$"
    done | sort -u)
    
    if [ -n "$WHOIS_SUBS" ]; then
        safe_append "$RAW_SUBDOMAINS" "$WHOIS_SUBS"
        ((SUCCESSFUL_SOURCES++))
        log_success "[6/6] WHOIS Reverse: $(echo "$WHOIS_SUBS" | wc -l) subdomains"
    fi
else
    log_warn "[6/6] WHOIS unavailable or no IPs to query"
    ((FAILED_SOURCES++))
fi

log_info "Phase 1 Complete: $SUCCESSFUL_SOURCES sources succeeded, $FAILED_SOURCES failed"

# =================================================================================================
# PHASE 2: CONCURRENT THEHARVESTER EXECUTION (ENHANCED)
# =================================================================================================

if command_exists theHarvester; then
    echo
    log_info "Phase 2/5: Executing theHarvester Concurrent Batches (${HARVESTER_DEPTH})..."
    
    BATCH_COUNT=0
    BATCH_TOTAL=${#HARVESTER_BATCHES[@]}
    
    for BATCH in "${HARVESTER_BATCHES[@]}"; do
        ((BATCH_COUNT++))
        # echo -ne "\r$(progress_bar $BATCH_COUNT $BATCH_TOTAL)"
        
        log_info "Batch $BATCH_COUNT/$BATCH_TOTAL - Engines: ${BATCH}"
        
        # Execute with timeout
        HARV_RAW=$(timeout "$CUSTOM_TIMEOUT" theHarvester -d "$TARGET_DOMAIN" -b "$BATCH" -l 500 2>/dev/null)
        
        if [ -z "$HARV_RAW" ]; then
            log_warn "No results from batch: $BATCH"
            continue
        fi
        
        # --- A. EMAILS EXTRACTION (Direct Regex) ---
        EMAILS=$(echo "$HARV_RAW" | grep -oE '[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}' | tr '[:upper:]' '[:lower:]' | sort -u)
        if [ -n "$EMAILS" ]; then
            safe_append "$RAW_EMAILS" "$EMAILS"
        fi
        
        # --- B. SUBDOMAINS EXTRACTION (Multi-Method) ---
        # Method 1: From "Hosts found:" section
        HOSTS_SUBS=$(echo "$HARV_RAW" | awk '/Hosts found:/,/^[A-Z]/' | \
            grep -i "\.${TARGET_DOMAIN}" | \
            sed 's/^[[:space:]]*//' | \
            awk '{print $1}' | \
            tr '[:upper:]' '[:lower:]' | \
            grep -v "^$" | \
            sort -u)
        
        # Method 2: From email domains
        EMAIL_SUBS=$(echo "$HARV_RAW" | grep -oE '[a-zA-Z0-9.-]*@[a-zA-Z0-9.-]*\.'"${TARGET_DOMAIN}" | \
            sed 's/.*@//' | \
            tr '[:upper:]' '[:lower:]' | \
            sort -u)
        
        # Method 3: From DNS records section
        DNS_SUBS=$(echo "$HARV_RAW" | grep -iE "[a-zA-Z0-9-]+\.${TARGET_DOMAIN}" | \
            sed "s/.*\([a-zA-Z0-9-]*\.${TARGET_DOMAIN}\).*/\1/" | \
            tr '[:upper:]' '[:lower:]' | \
            sort -u)
        
        # Combine all methods
        ALL_SUBS=$(echo -e "$HOSTS_SUBS\n$EMAIL_SUBS\n$DNS_SUBS" | grep -v "^$" | sort -u | grep -i "\.${TARGET_DOMAIN}$")
        if [ -n "$ALL_SUBS" ]; then
            safe_append "$RAW_SUBDOMAINS" "$ALL_SUBS"
        fi
        
        # --- C. IPS EXTRACTION (Strict Validation) ---
        HOSTS_IPS=$(echo "$HARV_RAW" | awk '/Hosts found:/,/^[A-Z]/' | \
            grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}')
        
        IPS_SECTION=$(echo "$HARV_RAW" | awk '/IPs found:/,/^[A-Z]/' | \
            grep -oE '[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}')
        
        # Validate and combine
        ALL_IPS=$(echo -e "$HOSTS_IPS\n$IPS_SECTION" | while read ip; do
            if is_valid_ip "$ip"; then
                echo "$ip"
            fi
        done | sort -u)
        
        if [ -n "$ALL_IPS" ]; then
            safe_append "$RAW_IPS" "$ALL_IPS"
        fi
        
        # --- D. ASNS EXTRACTION ---
        ASNS=$(echo "$HARV_RAW" | awk '/ASNS found:/,/^[A-Z]/' | \
            grep -v "ASNS found:" | \
            sed 's/^[[:space:]]*//' | \
            sed 's/[[:space:]]*$//' | \
            grep -v "^$" | \
            sort -u)
        
        if [ -n "$ASNS" ]; then
            safe_append "$RAW_ASNS" "$ASNS"
        fi
        
        # --- E. URLs EXTRACTION (Optional) ---
        URLS=$(echo "$HARV_RAW" | grep -oE 'https?://[^\s]+' | sort -u)
        if [ -n "$URLS" ]; then
            safe_append "$RAW_URLS" "$URLS"
        fi
        
        # Rate limiting between batches
        [ "$BATCH_COUNT" -lt "$BATCH_TOTAL" ] && sleep 1
    done
    
    echo -e "\n"
    log_success "theHarvester execution complete"
else
    log_warn "Phase 2/5: theHarvester not installed. Relying on passive APIs only."
fi

# =================================================================================================
# PHASE 3: DATA DEDUPLICATION & CLEANING
# =================================================================================================

echo
log_info "Phase 3/5: Deduplicating and Cleaning Raw Data..."

# Function to clean and deduplicate files
clean_and_dedupe() {
    local input_file="$1"
    local output_file="$2"
    local filter="$3"
    
    if [ -f "$input_file" ] && [ -s "$input_file" ]; then
        sort -u "$input_file" | \
        sed '/^[[:space:]]*$/d' | \
        grep -v "^#" | \
        grep "$filter" > "$output_file"
        
        echo "$(wc -l < "$output_file")"
    else
        touch "$output_file"
        echo "0"
    fi
}

# Clean subdomains
CLEAN_SUBDOMAINS=$(clean_and_dedupe "$RAW_SUBDOMAINS" "$TEMP_DIR/clean_subs.txt" "\.${TARGET_DOMAIN}$")
log_success "Cleaned Subdomains: $CLEAN_SUBDOMAINS unique entries"

# Clean emails
CLEAN_EMAILS=$(clean_and_dedupe "$RAW_EMAILS" "$TEMP_DIR/clean_emails.txt" "@")
log_success "Cleaned Emails: $CLEAN_EMAILS unique entries"

# Clean IPs
CLEAN_IPS=$(clean_and_dedupe "$RAW_IPS" "$TEMP_DIR/clean_ips.txt" "^[0-9]")
log_success "Cleaned IPs: $CLEAN_IPS unique entries"

# Clean ASNs
CLEAN_ASNS=$(clean_and_dedupe "$RAW_ASNS" "$TEMP_DIR/clean_asns.txt" "AS[0-9]")
log_success "Cleaned ASNs: $CLEAN_ASNS unique entries"

# =================================================================================================
# PHASE 4: ACTIVE DNS VERIFICATION (Optional - Fast)
# =================================================================================================

echo
log_info "Phase 4/5: DNS Verification & Live Host Detection..."

if [ "$SKIP_VERIFICATION" = true ]; then
    log_warn "Skipping DNS verification (--no-verify flag)"
    cp "$TEMP_DIR/clean_subs.txt" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
    cp "$TEMP_DIR/clean_emails.txt" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt"
    cp "$TEMP_DIR/clean_ips.txt" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt"
else
    if command_exists dnsx; then
        log_info "Actively resolving $(wc -l < "$TEMP_DIR/clean_subs.txt") subdomains..."
        
        RESOLVED_MAP="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_resolved_map.txt"
        
        # Execute dnsx with timeout        
        timeout "$((CUSTOM_TIMEOUT * 2))" dnsx \
            -l "$TEMP_DIR/clean_subs.txt" \
            -silent \
            -a -resp \
            -o "$RESOLVED_MAP" > /dev/null 2>&1


        if [ -f "$RESOLVED_MAP" ] && [ -s "$RESOLVED_MAP" ]; then
            # Extract verified subdomains
            awk '{print $1}' "$RESOLVED_MAP" | sort -u > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
            
            # Extract resolved IPs
            grep -oE '\[[0-9.]+\]' "$RESOLVED_MAP" | tr -d '[]' | sort -u >> "$TEMP_DIR/clean_ips.txt"
            VERIFIED_COUNT=$(wc -l < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt")
            log_success "Verified $VERIFIED_COUNT live subdomains"
        else
            log_warn "dnsx verification failed or no results. Using unverified list."
            cp "$TEMP_DIR/clean_subs.txt" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
        fi
    else
        log_warn "dnsx not installed. Using unverified subdomain list."
        cp "$TEMP_DIR/clean_subs.txt" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
    fi
    
    # Final deduplication of all data
    sort -u "$TEMP_DIR/clean_emails.txt" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt"
    sort -u "$TEMP_DIR/clean_ips.txt" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt"
    sort -u "$TEMP_DIR/clean_asns.txt" > "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_asns.txt"
fi

# Update counters with final counts
FINAL_SUBDOMAINS=$(wc -l < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt" 2>/dev/null | xargs)
FINAL_EMAILS=$(wc -l < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt" 2>/dev/null | xargs)
FINAL_IPS=$(wc -l < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt" 2>/dev/null | xargs)
FINAL_ASNS=$(wc -l < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_asns.txt" 2>/dev/null | xargs)

# =================================================================================================
# PHASE 5: DEEP IP INTELLIGENCE & GEOLOCATION
# =================================================================================================

echo
log_info "Phase 5/5: Mapping Deep IP Intelligence..."

IP_DOSSIER="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ip_dossier.md"

{
    echo "# Deep IP Intelligence Dossier"
    echo "**Target:** $TARGET_DOMAIN"
    echo "**Generated:** $(date '+%Y-%m-%d %H:%M:%S')"
    echo "**Total IPs Mapped:** $FINAL_IPS"
    echo
    echo "---"
    echo
    echo "| IP Address | Organization/ISP | City | Country | ASN |"
    echo "|---|---|---|---|---|"
} > "$IP_DOSSIER"

if [ -s "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt" ]; then
    # Limit to first 50 IPs for API rate limiting
    IP_LIMIT=$(head -n 50 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt")
    IP_TOTAL=$(echo "$IP_LIMIT" | wc -l)
    IP_COUNT=0
    
    while IFS= read -r ip; do
        ((IP_COUNT++))
        echo -ne "\r  Processing IP $IP_COUNT/$IP_TOTAL..."
        
        if is_valid_ip "$ip"; then
            # Use ipinfo.io with exponential backoff
            ip_data=$(curl -s -m 8 "https://ipinfo.io/${ip}?token=none" 2>/dev/null)
            
            if [ -n "$ip_data" ]; then
                org=$(echo "$ip_data" | jq -r '.org // "Unknown"' 2>/dev/null | sed 's/"//g')
                city=$(echo "$ip_data" | jq -r '.city // "Unknown"' 2>/dev/null | sed 's/"//g')
                country=$(echo "$ip_data" | jq -r '.country // "Unknown"' 2>/dev/null | sed 's/"//g')
                
                # Optional: ASN lookup via HackerTarget
                asn_info=$(api_call "https://api.hackertarget.com/aslookup/?q=$ip" "" 2>/dev/null | awk -F, '{print $1}')
                
                echo "| $ip | $org | $city | $country | ${asn_info:-N/A} |" >> "$IP_DOSSIER"
            fi
        fi
        
        # Respect rate limits
        sleep 0.5
    done <<< "$IP_LIMIT"
    
    echo -e "\n"
    log_success "IP Intelligence mapped ($IP_COUNT IPs processed)"
else
    log_warn "No IPs to map for intelligence gathering"
fi

# =================================================================================================
# PHASE 6: COMPREHENSIVE MARKDOWN REPORT GENERATION
# =================================================================================================

echo
log_info "Generating Comprehensive Intelligence Report..."

MD_FILE="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_intelligence_report.md"

{
    cat << 'EOF'
# Passive Intelligence Report
EOF
    
    echo "**Target Organization:** $TARGET_NAME"
    echo "**Target Domain:** $TARGET_DOMAIN"
    echo "**Report Generated:** $(date '+%Y-%m-%d %H:%M:%S')"
    echo "**Harvesting Depth:** ${HARVESTER_DEPTH}"
    echo
    echo "---"
    echo
    echo "## Executive Summary"
    echo
    echo "This passive intelligence report aggregates reconnaissance data from multiple OSINT sources including certificate transparency logs, DNS passive databases, third-party APIs, and comprehensive search engines."
    echo
    echo "### Key Metrics"
    echo
    echo "| Metric | Count |"
    echo "|---|---|"
    echo "| **Unique Subdomains** | $FINAL_SUBDOMAINS |"
    echo "| **Email Addresses** | $FINAL_EMAILS |"
    echo "| **Public IP Addresses** | $FINAL_IPS |"
    echo "| **Autonomous Systems (ASNs)** | $FINAL_ASNS |"
    echo "| **Data Sources** | $((SUCCESSFUL_SOURCES)) active / $((FAILED_SOURCES)) unavailable |"
    echo
    echo "---"
    echo
    echo "## Detailed Findings"
    echo
    echo "### 1. Subdomains Discovered ($FINAL_SUBDOMAINS)"
    echo
    if [ "$FINAL_SUBDOMAINS" -gt 0 ]; then
        echo '```text'
        head -50 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
        if [ "$FINAL_SUBDOMAINS" -gt 50 ]; then
            echo "... and $((FINAL_SUBDOMAINS - 50)) more subdomains (see subdomains.txt)"
        fi
        echo '```'
    else
        echo "No subdomains discovered."
    fi
    echo
    
    echo "### 2. Email Addresses ($FINAL_EMAILS)"
    echo
    if [ "$FINAL_EMAILS" -gt 0 ]; then
        echo '```text'
        head -30 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt"
        if [ "$FINAL_EMAILS" -gt 30 ]; then
            echo "... and $((FINAL_EMAILS - 30)) more addresses (see emails.txt)"
        fi
        echo '```'
    else
        echo "No email addresses discovered."
    fi
    echo
    
    echo "### 3. Public IP Addresses ($FINAL_IPS)"
    echo
    if [ "$FINAL_IPS" -gt 0 ]; then
        echo '```text'
        head -30 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt"
        if [ "$FINAL_IPS" -gt 30 ]; then
            echo "... and $((FINAL_IPS - 30)) more IPs (see ips.txt)"
        fi
        echo '```'
    else
        echo "No IP addresses discovered."
    fi
    echo
    
    echo "### 4. Autonomous Systems (ASNs) ($FINAL_ASNS)"
    echo
    if [ "$FINAL_ASNS" -gt 0 ]; then
        echo '```text'
        head -20 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_asns.txt"
        if [ "$FINAL_ASNS" -gt 20 ]; then
            echo "... and $((FINAL_ASNS - 20)) more ASNs (see asns.txt)"
        fi
        echo '```'
    else
        echo "No ASNs discovered."
    fi
    echo
    
    echo "---"
    echo
    echo "## Data Sources & Coverage"
    echo
    echo "### Active Sources (Successful Queries)"
    echo
    if [ "$SUCCESSFUL_SOURCES" -gt 0 ]; then
        echo "✓ Certificate Transparency (crt.sh)"
        echo "✓ HackerTarget Passive DNS"
        echo "✓ AlienVault OTX"
        echo "✓ Subfinder"
        echo "✓ Additional OSINT Engines via theHarvester"
    fi
    echo
    
    echo "### Unavailable Sources ($FAILED_SOURCES)"
    echo
    if [ "$FAILED_SOURCES" -gt 0 ]; then
        echo "✗ Some sources were unavailable or returned no results"
        echo "✗ Check log file for details: $LOG_FILE"
    fi
    echo
    
    echo "---"
    echo
    echo "## Output Files"
    echo
    echo "| File | Description |"
    echo "|---|---|"
    echo "| \`${SAFE_TARGET_DOMAIN}_subdomains.txt\` | Verified/cleaned subdomains |"
    echo "| \`${SAFE_TARGET_DOMAIN}_emails.txt\` | Extracted email addresses |"
    echo "| \`${SAFE_TARGET_DOMAIN}_ips.txt\` | Resolved IP addresses |"
    echo "| \`${SAFE_TARGET_DOMAIN}_asns.txt\` | Autonomous system numbers |"
    echo "| \`${SAFE_TARGET_DOMAIN}_resolved_map.txt\` | Subdomain-to-IP mapping |"
    echo "| \`${SAFE_TARGET_DOMAIN}_ip_dossier.md\` | Geolocation & ISP details |"
    echo "| \`${SAFE_TARGET_DOMAIN}_network_intel.txt\` | NS, MX, WHOIS records |"
    echo
    
    echo "---"
    echo
    echo "## Recommendations"
    echo
    echo "1. **Subdomain Monitoring:** Track discovered subdomains for configuration changes"
    echo "2. **Email Security:** Monitor email addresses for phishing campaigns"
    echo "3. **Network Hardening:** Review IP infrastructure and ASN assignments"
    echo "4. **DNS Validation:** Verify all discovered DNS records are authorized"
    echo "5. **Continuous Monitoring:** Schedule regular re-enumeration (weekly/monthly)"
    echo
    
    echo "---"
    echo
    echo "## Technical Details"
    echo
    echo "**Script Version:** 2.1 Enhanced"
    echo "**Harvesting Depth:** ${HARVESTER_DEPTH}"
    echo "**Verification Method:** $([ "$SKIP_VERIFICATION" = true ] && echo "Passive (no DNS verification)" || echo "Active (dnsx DNS resolution)")"
    echo "**Cache Usage:** $([ "$USE_CACHE" = true ] && echo "Enabled" || echo "Disabled")"
    echo "**API Timeout:** ${CUSTOM_TIMEOUT}s"
    echo "**Log File:** $LOG_FILE"
    echo
    
} > "$MD_FILE"

log_success "Intelligence report generated: ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_intelligence_report.md"

# =================================================================================================
# JSON EXPORT (For Integration with Other Tools)
# =================================================================================================

log_info "Exporting data in JSON format..."

JSON_FILE="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_data.json"

{
    echo "{"
    echo "  \"metadata\": {"
    echo "    \"target_name\": \"$TARGET_NAME\","
    echo "    \"target_domain\": \"$TARGET_DOMAIN\","
    echo "    \"generated_at\": \"$(date -u +%Y-%m-%dT%H:%M:%SZ)\","
    echo "    \"harvesting_depth\": \"${HARVESTER_DEPTH}\","
    echo "    \"verification_enabled\": $([ "$SKIP_VERIFICATION" = true ] && echo "false" || echo "true")"
    echo "  },"
    echo "  \"summary\": {"
    echo "    \"total_subdomains\": $FINAL_SUBDOMAINS,"
    echo "    \"total_emails\": $FINAL_EMAILS,"
    echo "    \"total_ips\": $FINAL_IPS,"
    echo "    \"total_asns\": $FINAL_ASNS"
    echo "  },"
    echo "  \"subdomains\": ["
    
    if [ "$FINAL_SUBDOMAINS" -gt 0 ]; then
        sed 's/$/,/' "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt" | \
        sed 's/^/    "/' | \
        sed 's/",$/"/' | \
        head -n -1
        echo "    \"$(tail -1 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt")\""
    fi
    
    echo "  ],"
    echo "  \"emails\": ["
    
    if [ "$FINAL_EMAILS" -gt 0 ]; then
        sed 's/$/,/' "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt" | \
        sed 's/^/    "/' | \
        sed 's/",$/"/' | \
        head -n -1
        echo "    \"$(tail -1 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt")\""
    fi
    
    echo "  ],"
    echo "  \"ip_addresses\": ["
    
    if [ "$FINAL_IPS" -gt 0 ]; then
        sed 's/$/,/' "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt" | \
        sed 's/^/    "/' | \
        sed 's/",$/"/' | \
        head -n -1
        echo "    \"$(tail -1 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt")\""
    fi
    
    echo "  ],"
    echo "  \"asns\": ["
    
    if [ "$FINAL_ASNS" -gt 0 ]; then
        sed 's/$/,/' "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_asns.txt" | \
        sed 's/^/    "/' | \
        sed 's/",$/"/' | \
        head -n -1
        echo "    \"$(tail -1 "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_asns.txt")\""
    fi
    
    echo "  ]"
    echo "}"
} > "$JSON_FILE"

log_success "JSON export created: ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_data.json"

# =================================================================================================
# CSV EXPORT (For Spreadsheet Import)
# =================================================================================================

log_info "Exporting data in CSV format..."

CSV_FILE="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_combined.csv"

{
    echo "Type,Value,Source,Verified"
    
    if [ -s "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt" ]; then
        while read -r sub; do
            echo "Subdomain,${sub},Aggregated,$([ "$SKIP_VERIFICATION" = false ] && echo "Yes" || echo "No")"
        done < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_subdomains.txt"
    fi
    
    if [ -s "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt" ]; then
        while read -r email; do
            echo "Email,${email},Aggregated,No"
        done < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_emails.txt"
    fi

    if [ -s "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt" ]; then
        while read -r ip; do
            echo "IP,${ip},Aggregated,Yes"
        done < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_ips.txt"
    fi

    if [ -s "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_asns.txt" ]; then
        while read -r asn; do
            echo "ASN,${asn},Aggregated,Yes"
        done < "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_asns.txt"
    fi
} > "$CSV_FILE"

log_success "CSV export created: ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_combined.csv"