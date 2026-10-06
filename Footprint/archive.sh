#!/bin/bash
# Footprint/Archive.sh

# Description   : Historical Domain Tracking and Endpoint Reconnaissance querying web archives.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.0 (Wayback CDX & Parameter Extraction Engine)
# Date          : 06-Oct-2026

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

if [ "$#" -lt 1 ]; then
    echo -e "${RED}Usage: $0 <target_domain> [target_name]${RESET}"
    exit 1
fi

TARGET_DOMAIN="$1"
TARGET_NAME="${2:-$TARGET_DOMAIN}"

SAFE_TARGET_NAME="${TARGET_NAME// /_}"
SAFE_TARGET_DOMAIN="${TARGET_DOMAIN// /_}"
OUTPUT_DIR="$HOME/Output"
mkdir -p "$OUTPUT_DIR"

TEMP_DIR=$(mktemp -d -t archive-XXXXXX)
trap 'rm -rf "$TEMP_DIR"' EXIT

RAW_URLS="$TEMP_DIR/raw_urls.txt"
SENSITIVE_FILES="$TEMP_DIR/sensitive_files.txt"
PARAMS_URLS="$TEMP_DIR/params_urls.txt"
ARCHIVE_SUBS="$TEMP_DIR/archive_subdomains.txt"

touch "$RAW_URLS" "$SENSITIVE_FILES" "$PARAMS_URLS" "$ARCHIVE_SUBS"

echo
echo -e "${YELLOW}[+] Initiating Historical Archive & Domain Tracking Engine... ⬎${RESET}"
echo -e "${CYAN}[*] Target Domain:${GREEN}${TARGET_DOMAIN}${RESET}"
echo

# =================================================================================================
# 1. WAYBACK MACHINE CDX API HARVESTING (Zero-Key Native Endpoint Extraction)
# =================================================================================================
echo -e "${CYAN}[*] Querying Wayback Machine CDX API for historical snapshots...${RESET}"

# Query CDX API for original URLs (collapsed by URL key to eliminate duplicates)
curl -s -m 35 "https://web.archive.org/cdx/search/cdx?url=*.${TARGET_DOMAIN}/*&output=json&fl=original,timestamp&collapse=urlkey&limit=3000" 2>/dev/null > "$TEMP_DIR/cdx_raw.json"

if [ -s "$TEMP_DIR/cdx_raw.json" ]; then
    # Extract URLs and timestamps, skipping JSON header array
    jq -r '.[1:][] | .[0]' "$TEMP_DIR/cdx_raw.json" 2>/dev/null >> "$RAW_URLS"
    
    FIRST_SEEN=$(jq -r '.[1][1]' "$TEMP_DIR/cdx_raw.json" 2>/dev/null | head -n 1)
    LAST_SEEN=$(jq -r '.[-1][1]' "$TEMP_DIR/cdx_raw.json" 2>/dev/null | tail -n 1)
fi

# Optional: Run waybackurls or gau if installed for broader coverage
if command_exists waybackurls; then
    echo -e "${CYAN}[*] Running waybackurls utility...${RESET}"
    waybackurls "$TARGET_DOMAIN" 2>/dev/null >> "$RAW_URLS"
elif command_exists gau; then
    echo -e "${CYAN}[*] Running gau utility...${RESET}"
    gau "$TARGET_DOMAIN" --subs 2>/dev/null >> "$RAW_URLS"
fi

# =================================================================================================
# 2. FILTERING, PARSING & CATEGORIZATION
# =================================================================================================
CLEAN_URLS="$TEMP_DIR/clean_urls.txt"

if [ -s "$RAW_URLS" ]; then
    sort -u "$RAW_URLS" | grep -Ei "^https?://" | grep -Eiv "\.(png|jpg|jpeg|gif|svg|ico|css|woff|woff2|ttf|eot)(\?.*)?$" > "$CLEAN_URLS"
    # A. Isolate Sensitive Historical Documents & Backups
    grep -Ei "\.(pdf|xls|xlsx|doc|docx|sql|dump|bak|old|backup|env|log|conf|config|ini|tar|gz|zip|7z|json|xml)(\?.*)?$" "$CLEAN_URLS" \vert{} sort -u > "$SENSITIVE_FILES"

    # B. Isolate Parameterized Endpoints (Dynamic Targets)
    grep -E "\?" "$CLEAN_URLS" \vert{} sort -u > "$PARAMS_URLS"

    # C. Extract Historical Subdomains Discovered in Archives
    sed -e 's|^[^/]*//||' -e 's|/.*$\vert{}\vert{}' -e 's\vert{}:.*$||' "$CLEAN_URLS" \vert{} grep -i "\.${TARGET_DOMAIN}$" \vert{} tr '[:upper:]' '[:lower:]' \vert{} sort -u > "$ARCHIVE_SUBS"

else
    echo -e "${RED}[!] No historical data retrieved from archives.${RESET}"
    touch "$CLEAN_URLS" "$SENSITIVE_FILES" "$PARAMS_URLS" "$ARCHIVE_SUBS"
fi

# =================================================================================================
# 3. METRICS & FILE EXPORTS
# =================================================================================================
TOTAL_URLS=$(wc -l < "$CLEAN_URLS")
TOTAL_SENSITIVE=$(wc -l < "$SENSITIVE_FILES")
TOTAL_PARAMS=$(wc -l < "$PARAMS_URLS")
TOTAL_ARCH_SUBS=$(wc -l < "$ARCHIVE_SUBS")

# Save permanent output files
cp "$CLEAN_URLS" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_endpoints.txt"
cp "$SENSITIVE_FILES" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_sensitive_files.txt"
cp "$PARAMS_URLS" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_parameters.txt"
cp "$ARCHIVE_SUBS" "$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_subdomains.txt"

# Comprehensive Markdown Dossier
DOSSIER_FILE="$OUTPUT_DIR/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_dossier.md"
{
    echo "# Historical Archive & Domain Tracking: ${TARGET_DOMAIN}"
    echo "Entity: ${TARGET_NAME}"
    echo "Generated: $(date '+%Y-%m-%d %H:%M:%S')"
    echo
    echo "---"
    echo "## Archive Telemetry"
    [[ -n "$FIRST_SEEN" ]] && echo "- **Earliest Recorded Snapshot:** ${FIRST_SEEN:0:4}-${FIRST_SEEN:4:2}-${FIRST_SEEN:6:2} (UTC)"
    [[ -n "$LAST_SEEN" ]] && echo "- **Most Recent Snapshot:** ${LAST_SEEN:0:4}-${LAST_SEEN:4:2}-${LAST_SEEN:6:2} (UTC)"
    echo "- **Total Meaningful Endpoints:** ${TOTAL_URLS}"
    echo "- **Sensitive Files Identified:** ${TOTAL_SENSITIVE}"
    echo "- **Parameterized URLs Identified:** ${TOTAL_PARAMS}"
    echo "- **Historical Subdomains Discovered:** ${TOTAL_ARCH_SUBS}"
    echo
    echo "---"
    echo "## Discovered Sensitive Files (${TOTAL_SENSITIVE})"
    if [ "$TOTAL_SENSITIVE" -gt 0 ]; then
        echo '```text'
        head -n 50 "$SENSITIVE_FILES"
        [[ "$TOTAL_SENSITIVE" -gt 50 ]] && echo "... and $((TOTAL_SENSITIVE - 50)) more in ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_sensitive_files.txt"
        echo '```'
    else
        echo "No sensitive file extensions recorded in public archives."
    fi
    echo
    echo "## Parameterized Endpoints Sample (Top 30)"
    if [ "$TOTAL_PARAMS" -gt 0 ]; then
        echo '```text'
        head -n 30 "$PARAMS_URLS"
        [[ "$TOTAL_PARAMS" -gt 30 ]] && echo "... and $((TOTAL_PARAMS - 30)) more in ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_parameters.txt"
        echo '```'
    else
        echo "No dynamic parameters indexed in public archives."
    fi
} > "$DOSSIER_FILE"

# =================================================================================================
# 4. TERMINAL REPORT
# =================================================================================================
echo -e "${GREEN}[+] Historical Archive Reconnaissance Complete:${RESET}"
[[ -n "$FIRST_SEEN" ]] && echo -e "  ├── ${MAGENTA}Archive Timeline :${RESET} ${FIRST_SEEN:0:4} to ${LAST_SEEN:0:4}"
echo -e "  ├── ${MAGENTA}Unique Endpoints :${RESET} ${GREEN}${TOTAL_URLS}${RESET}"
echo -e "  ├── ${MAGENTA}Sensitive Files  :${RESET} ${YELLOW}${TOTAL_SENSITIVE}${RESET} (saved to ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_sensitive_files.txt)"
echo -e "  ├── ${MAGENTA}Dynamic URLs     :${RESET} ${YELLOW}${TOTAL_PARAMS}${RESET} (saved to ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_parameters.txt)"
echo -e "  ├── ${MAGENTA}Archive Subdomains:${RESET} ${CYAN}${TOTAL_ARCH_SUBS}${RESET} (saved to ${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_archive_subdomains.txt)"
echo -e "  └── ${CYAN}Archive Dossier  :${RESET} ${GREEN}${DOSSIER_FILE}${RESET}"
echo