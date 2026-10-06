#!/bin/bash
# Footprint/Social.sh

# Description   : This script generates social media search links and algorithmic username permutations for a specified target, mapping identities across mainstream and technical OSINT platforms.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 2.0 (Identity Permutation Engine)
# Date          : 30-Sep-2026

# --- Color Definitions ---
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
BRACKET_COLOR="\e[35m"
CYAN="\e[36m"
RESET="\e[0m"

# --- Core Functions ---
print_links() {
    echo -e "${CYAN}$1${RESET}"
    echo
    shift
    for link in "$@"; do
        echo -e "${BRACKET_COLOR}[*]${YELLOW} ~ ${RESET}$link${RESET}"
        sleep 0.05
    done
    echo
}

url_encode() {
    printf '%s' "$1" | jq -sRr @uri 2>/dev/null || python3 -c "import urllib.parse, sys; print(urllib.parse.quote(sys.argv[1]))" "$1"
}

prompt_for_input() {
    read -p "$1" input
    echo "$input"
}

# --- Username Permutation Engine ---
# Generates corporate and standard username variations from a full name
generate_permutations() {
    local name="$1"
    # Clean input: lowercase, keep only alphanumeric and spaces
    local clean_name=$(echo "$name" | tr '[:upper:]' '[:lower:]' | tr -cd 'a-z0-9 ')
    local first_name=$(echo "$clean_name" | awk '{print $1}')
    local last_name=$(echo "$clean_name" | awk '{print $NF}')
    local perms=()

    if [[ -n "$first_name" && -n "$last_name" && "$first_name" != "$last_name" ]]; then
        local fi=${first_name:0:1}
        local li=${last_name:0:1}

        perms+=(
            "${first_name}${last_name}"       # johndoe
            "${first_name}.${last_name}"      # john.doe
            "${first_name}_${last_name}"      # john_doe
            "${first_name}-${last_name}"      # john-doe
            "${last_name}${first_name}"       # doejohn
            "${fi}${last_name}"               # jdoe
            "${first_name}${li}"              # johnd
            "${fi}${li}"                      # jd
        )
    else
        perms+=("$first_name")
    fi

    # Return unique permutations
    echo "${perms[@]}" | tr ' ' '\n' | sort -u | tr '\n' ' '
}

# Check for required arguments
if [ "$#" -lt 2 ]; then
    echo -e "${RED}Usage: $0 <target_name> <target_domain> [target_handle]${RESET}"
    exit 1
fi

TARGET_NAME="$1"
TARGET_DOMAIN="$2"
# Accept the 3rd argument from Footprint.sh, fallback to Target Name if missing
CUSTOM_NAME="${3:-$TARGET_NAME}"
BASE_HANDLE="${CUSTOM_NAME:-$TARGET_NAME}"

# Generate the permutation array
read -r -a PERMUTATIONS <<< "$(generate_permutations "$BASE_HANDLE")"

echo
echo -e "${YELLOW}[+] Algorithmic Identity & Social Media Mapping ⬎${RESET}"
echo

# --- 1. MAINSTREAM SOCIAL MEDIA (Search Based) ---
print_links "Global Searches for: $TARGET_NAME" \
    "https://www.facebook.com/search/top/?q=$(url_encode "$TARGET_NAME")" \
    "https://twitter.com/search?q=$(url_encode "$TARGET_NAME")&src=typed_query&f=user" \
    "https://www.linkedin.com/search/results/people/?keywords=$(url_encode "$TARGET_NAME")" \
    "https://www.instagram.com/explore/tags/$(url_encode "${TARGET_NAME// /}")/" \
    "https://www.reddit.com/search/?q=$(url_encode "$TARGET_NAME")&type=user" \
    "https://www.youtube.com/results?search_query=$(url_encode "$TARGET_NAME")" \
    "https://www.pinterest.com/search/users/?q=$(url_encode "$TARGET_NAME")" \
    "https://www.tumblr.com/search/$(url_encode "$TARGET_NAME")" \
    "https://discordservers.com/search?q=$(url_encode "$TARGET_NAME")"

# --- 2. PERMUTATION PROFILING (Direct Profile Targeting) ---
echo -e "${CYAN}Executing Direct Profile Checks against ${#PERMUTATIONS[@]} Username Permutations...${RESET}"
echo -e "${BLUE}Permutations generated: ${PERMUTATIONS[*]}${RESET}\n"

github_links=()
keybase_links=()
hackerone_links=()
stack_links=()
telegram_links=()

for handle in "${PERMUTATIONS[@]}"; do
    # Developer & Technical Hubs
    github_links+=("https://github.com/$(url_encode "$handle")")
    keybase_links+=("https://keybase.io/$(url_encode "$handle")")
    stack_links+=("https://stackoverflow.com/users/$(url_encode "$handle")")
    
    # Bug Bounty & Security Platforms
    hackerone_links+=("https://hackerone.com/$(url_encode "$handle")")
    
    # Messaging & Alternative
    telegram_links+=("https://t.me/$(url_encode "$handle")")
done

print_links "GitHub Profiles" "${github_links[@]}"
print_links "Keybase Cryptographic Identities" "${keybase_links[@]}"
print_links "StackOverflow Developer Accounts" "${stack_links[@]}"
print_links "HackerOne / Bug Bounty Profiles" "${hackerone_links[@]}"
print_links "Telegram Handlers" "${telegram_links[@]}"

# --- 3. IDENTITY AGGREGATORS & DATABASES ---
print_links "Universal OSINT Identity Engines" \
    "https://whatsmyname.app/?q=$(url_encode "${PERMUTATIONS[0]}")" \
    "https://namechk.com/?q=$(url_encode "${PERMUTATIONS[0]}")" \
    "https://instantusername.com/?q=$(url_encode "${PERMUTATIONS[0]}")"

echo -e "${GREEN}[+] Social intelligence mapping complete.${RESET}"
echo