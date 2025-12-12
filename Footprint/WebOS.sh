#!/bin/bash
# Footprint/WebOS.sh

# Description   : This script performs web OS detection on a specified domain using Nmap, extracting and displaying the operating system guesses from the scan results.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.0
# Date          : 15-Jun-2024

# Color definitions
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
CYAN="\e[36m"
RESET="\e[0m"

# Check if domain is provided
if [ -z "$1" ]; then
    echo
    echo -e "${RED}Usage: $0 <domain>${RESET}"
    exit 1
fi

DOMAIN=$1

# Check if nmap is installed
if ! command -v nmap &> /dev/null; then
    echo
    echo -e "${RED}Nmap is not installed. Please install it and try again.${RESET}"
    exit 1
fi

echo
echo -e "${YELLOW}[+] Performing Web OS Detection on $DOMAIN... ⬎ ${RESET}"
echo

# Run nmap command to detect OS and capture output
NMAP_OUTPUT=$(sudo nmap -Pn -O -T3 "$DOMAIN" 2>/dev/null)

# Check if the command was successful
if [ $? -eq 0 ]; then
    # Extract OS guesses
    OS_GUESSES=$(echo "$NMAP_OUTPUT" | grep -oP 'Aggressive OS guesses: .*' | sed 's/Aggressive OS guesses: //; s/,/\n/g')

    if [ -n "$OS_GUESSES" ]; then
        echo -e "${GREEN}Findings:${RESET}"
        echo "$OS_GUESSES" | sed 's/^/ /'  # Format output with indentation
        echo
    else
        echo -e "${RED}No OS guesses found for $DOMAIN.${RESET}"
        # Optionally, print the full Nmap output for debugging
        echo -e "${YELLOW}Full Nmap Output:${RESET}"
        echo "$NMAP_OUTPUT"
    fi
else
    echo
    echo -e "${RED}Failed to detect OS on $DOMAIN. Please ensure you have the necessary permissions and that the domain is valid.${RESET}"
    exit 1
fi

unset NMAP_OUTPUT
unset DOMAIN