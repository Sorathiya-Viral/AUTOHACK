#!/bin/bash
# Footprint/Harvest.sh

# Description   : This script automates data harvesting using theHarvester tool for a specified target, allowing users to choose the level of information gathering and compiling results from multiple sources.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.0
# Date          : 10-Jun-2024

# Color definitions
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
RESET="\e[0m"

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check if theHarvester is installed
check_theharvester() {
    if ! command_exists theHarvester; then
        echo -e "${RED}Error: theHarvester is not installed. Please install it first.${RESET}"
        exit 1
    fi
}

# Function to display level options
display_levels() {
    echo
    echo -e "${CYAN}Choose the level of information gathering :${RESET}"
    echo "1. Normal Level (Top 5 sources)"
    echo "2. Advance Level (Top 10 sources)"
    echo "3. Comprehensive Level (All sources)"
    echo "0. Skip"
    echo
}

# Function to select sources based on level
select_sources() {
    case $1 in
        1) SOURCES=("anubis" "baidu" "bing" "duckduckgo" "virustotal") ;;  # Top 5 sources
        2) SOURCES=("anubis" "baidu" "bevigil" "binaryedge" "bing" "bingapi" "bufferoverun" "brave" "censys" "duckduckgo") ;;  # Top 10 sources
        3) SOURCES=("anubis" "baidu" "bevigil" "binaryedge" "bing" "bingapi" "bufferoverun" "brave" "censys" "certspotter" "criminalip" "crtsh" "dnsdumpster" "fullhunt" "github-code" "hackertarget" "hunter" "hunterhow" "intelx" "netlas" "onyphe" "otx" "pentesttools" "projectdiscovery" "rapiddns" "rocketreach" "securityTrails" "sitedossier" "subdomaincenter" "subdomainfinderc99" "threatminer" "tomba" "urlscan" "virustotal" "yahoo" "zoomeye") ;;  # All sources
        0) 
            echo
            echo -e "${RED}Skipping the harvesting process...${RESET}"
            exit 0
            ;;
        *) echo -e "${RED}Invalid selection${RESET}"; exit 1 ;;
    esac
}

# Main script execution
echo
echo -e "${YELLOW}[+] Data Harvesting ⬎ ${RESET}"
echo
check_theharvester

# Check if the correct number of arguments is provided
if [ "$#" -lt 2 ]; then
    echo -e "${RED}Usage: $0 <target_name> <target_domain>${RESET}"
    exit 1
fi

TARGET_NAME="$1"
TARGET_DOMAIN="$2"

# Display level options and get user input
display_levels
read -p "Enter your choice (0-3): " LEVEL_CHOICE
select_sources "$LEVEL_CHOICE"

# Initialize variables to hold combined results
COMBINED_EMAILS=""
COMBINED_HOSTS=""
COMBINED_IPS=""
COMBINED_SUBDOMAINS=""
COMBINED_ASNS=""

# Array to track sources with no results
NO_RESULTS_SOURCES=()

echo
echo -e "${YELLOW}[+] Running theHarvester for ${TARGET_NAME} (${TARGET_DOMAIN}) using multiple sources...${RESET}"
echo

# Loop through each source and execute theHarvester
for SOURCE in "${SOURCES[@]}"; do
    echo -e "${CYAN}[*] Using $SOURCE ... ${RESET}"

    OUTPUT=$(theHarvester -d "$TARGET_DOMAIN" -b "$SOURCE" -l 1000 2>/dev/null)  # Increased limit to 1000

    # Initialize flags to check if any results were found
    EMAILS_FOUND=false
    HOSTS_FOUND=false
    IPS_FOUND=false
    SUBDOMAINS_FOUND=false
    ASNS_FOUND=false

    # Parse the output for emails, hosts, IPs, subdomains, and ASNs
    if [[ $OUTPUT == *"Emails found:"* ]]; then
        EMAILS=$(echo "$OUTPUT" | awk '/Emails found:/ {getline; while(getline && NF) print $0}')
        if [ -n "$EMAILS" ]; then
            COMBINED_EMAILS+="$SOURCE:\n$EMAILS"$'\n\n'  # Add source name and double newline for spacing
            EMAILS_FOUND=true
        fi
    fi

    if [[ $OUTPUT == *"Hosts found:"* ]]; then
        HOSTS=$(echo "$OUTPUT" | awk '/Hosts found:/ {getline; getline; while(getline && NF) print $0}')
        if [ -n "$HOSTS" ]; then
            COMBINED_HOSTS+="$SOURCE:\n$HOSTS"$'\n\n'  # Add source name and double newline for spacing
            HOSTS_FOUND=true
        fi
    fi

    if [[ $OUTPUT == *"IPs found:"* ]]; then
        IPS=$(echo "$OUTPUT" | awk '/IPs found:/ {getline; while(getline && NF) print $0}')
        if [ -n "$IPS" ]; then
            COMBINED_IPS+="$SOURCE:\n$IPS"$'\n\n'  # Add source name and double newline for spacing
            IPS_FOUND=true
        fi
    fi

    if [[ $OUTPUT == *"Subdomains found:"* ]]; then
        SUBDOMAINS=$(echo "$OUTPUT" | awk '/Subdomains found:/ {getline; while(getline && NF) print $0}')
        if [ -n "$SUBDOMAINS" ]; then
            COMBINED_SUBDOMAINS+="$SOURCE:\n$SUBDOMAINS"$'\n\n'  # Add source name and double newline for spacing
            SUBDOMAINS_FOUND=true
        fi
    fi

    if [[ $OUTPUT == *"ASNS found:"* ]]; then
        ASNS=$(echo "$OUTPUT" | awk '/ASNS found:/ {getline; while(getline && NF) print $0}')
        if [ -n "$ASNS" ]; then
            COMBINED_ASNS+="$SOURCE:\n$ASNS"$'\n\n'  # Add source name and double newline for spacing
            ASNS_FOUND=true
        fi
    fi

    # If no results were found for any category, add the source to the no results list
    if ! $EMAILS_FOUND && ! $HOSTS_FOUND && ! $IPS_FOUND && ! $SUBDOMAINS_FOUND && ! $ASNS_FOUND; then
        NO_RESULTS_SOURCES+=("$SOURCE")
    fi
done

# Remmove White spaces from TARGET_NAME and TARGET_DOMAIN for filename
SAFE_TARGET_NAME="${TARGET_NAME// /_}"
SAFE_TARGET_DOMAIN="${TARGET_DOMAIN// /_}"

# Prepare the output file with a dynamic name
OUTPUT_FILE="$HOME/Output/${SAFE_TARGET_NAME}_${SAFE_TARGET_DOMAIN}_harvested_data.md"  # Change to .md for Markdown
{
    echo -e "# Combined results for ${TARGET_NAME} (${TARGET_DOMAIN})\n"

    if [ -n "$COMBINED_EMAILS" ]; then
        echo -e "## Emails found:\n$COMBINED_EMAILS"
    else
        echo -e "No emails found.\n"
    fi

    if [ -n "$COMBINED_HOSTS" ]; then
        echo -e "## Hosts found:\n$COMBINED_HOSTS"
    else
        echo -e "No hosts found.\n"
    fi

    if [ -n "$COMBINED_IPS" ]; then
        echo -e "## IPs found:\n$COMBINED_IPS"
    else
        echo -e "No IPs found.\n"
    fi

    if [ -n "$COMBINED_SUBDOMAINS" ]; then
        echo -e "## Subdomains found:\n$COMBINED_SUBDOMAINS"
    else
        echo -e "No subdomains found.\n"
    fi

    if [ -n "$COMBINED_ASNS" ]; then
        echo -e "## ASNs found:\n$COMBINED_ASNS"
    else
        echo -e "No ASNs found.\n"
    fi

    # Display sources that provided no results
    if [ ${#NO_RESULTS_SOURCES[@]} -ne 0 ]; then
        echo -e "## Sources with no results:"
        for NO_RESULT_SOURCE in "${NO_RESULTS_SOURCES[@]}"; do
            echo -e "- $NO_RESULT_SOURCE"
        done
    else
        echo -e "All sources provided results!"
    fi
} > "$OUTPUT_FILE"

echo
# Notify the user that the data has been saved
echo -e "${GREEN}Results have been saved to $OUTPUT_FILE.${RESET}"
echo
