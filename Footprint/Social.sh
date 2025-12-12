#!/bin/bash
# Footprint/Social.sh

# Description   : This script generates social media search links for a specified target name and domain, allowing users to quickly access various social media platforms to gather information about the target.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.0
# Date          : 12-Jun-2024

# Color definitions
RED="\e[31m"
GREEN="\e[32m"
YELLOW="\e[33m"
BLUE="\e[34m"
BRACKET_COLOR="\e[35m"
CYAN="\e[36m"
RESET="\e[0m"

# Function to print links
print_links() {
    echo -e "${CYAN}$1 Links${RESET}"
    echo
    shift
    for link in "$@"; do
        echo -e "${BRACKET_COLOR}[*]${YELLOW} ~ ${RESET}$link${RESET}"
        sleep 0.1
    done
    echo
}

# Function to encode URL
url_encode() {
    printf '%s' "$1" | jq -sRr @uri
}

# Function to prompt for user input
prompt_for_input() {
    read -p "$1" input
    echo "$input"
}

# Check for required arguments
if [ "$#" -ne 2 ]; then
    echo -e "${RED}Usage: $0 <target_name> <target_domain>${RESET}"
    exit 1
fi

TARGET_NAME="$1"
TARGET_DOMAIN="$2"

# Prompt for custom name
CUSTOM_NAME=$(prompt_for_input "Enter a custom name (press Enter to skip): ")

# Use CUSTOM_NAME if provided, otherwise use TARGET_NAME
CUSTOM_NAME="${CUSTOM_NAME:-$TARGET_NAME}"

echo
echo -e "${YELLOW}[+] Social Media Presence ⬎${RESET}"
echo
# Default Queries
print_links "Default $TARGET_NAME" \
    "https://www.facebook.com/search/top/?q=$(url_encode "$TARGET_NAME")" \
    "https://www.facebook.com/pages/search/?q=$(url_encode "$TARGET_NAME")" \
    "https://www.facebook.com/groups/search/?query=$(url_encode "$TARGET_NAME")" \
    "https://www.facebook.com/events/search/?q=$(url_encode "$TARGET_NAME")" \
    "https://www.facebook.com/marketplace/search/?query=$(url_encode "$TARGET_NAME")" \
    "https://www.facebook.com/$(url_encode "$TARGET_NAME")"  # Profile link

print_links "Twitter" \
    "https://twitter.com/search?q=$(url_encode "$TARGET_NAME")" \
    "https://twitter.com/search?q=from%3A$(url_encode "$TARGET_NAME")" \
    "https://twitter.com/hashtag/$(url_encode "$TARGET_NAME")" \
    "https://twitter.com/i/lists/$(url_encode "$TARGET_NAME")" \
    "https://twitter.com/i/moments/$(url_encode "$TARGET_NAME")" \
    "https://twitter.com/$(url_encode "$TARGET_NAME")"  # Profile link

print_links "LinkedIn" \
    "https://www.linkedin.com/search/results/people/?keywords=$(url_encode "$TARGET_NAME")" \
    "https://www.linkedin.com/search/results/companies/?keywords=$(url_encode "$TARGET_NAME")" \
    "https://www.linkedin.com/jobs/search/?keywords=$(url_encode "$TARGET_NAME")" \
    "https://www.linkedin.com/search/results/groups/?keywords=$(url_encode "$TARGET_NAME")" \
    "https://www.linkedin.com/search/results/content/?keywords=$(url_encode "$TARGET_NAME")" \
    "https://www.linkedin.com/in/$(url_encode "$TARGET_NAME")"  # Profile link

print_links "Instagram" \
    "https://www.instagram.com/explore/tags/$(url_encode "$TARGET_NAME")/" \
    "https://www.instagram.com/$(url_encode "$TARGET_NAME")/" \
    "https://www.instagram.com/stories/$(url_encode "$TARGET_NAME")/" \
    "https://www.instagram.com/explore/?q=$(url_encode "$TARGET_NAME")" \
    "https://www.instagram.com/$(url_encode "$TARGET_NAME")/highlights/"  # Highlights link

print_links "Reddit" \
    "https://www.reddit.com/search/?q=$(url_encode "$TARGET_NAME")" \
    "https://www.reddit.com/r/$(url_encode "$TARGET_NAME")/" \
    "https://www.reddit.com/r/all/search?q=$(url_encode "$TARGET_NAME")" \
    "https://www.reddit.com/user/$(url_encode "$TARGET_NAME")/comments/" \
    "https://www.reddit.com/user/$(url_encode "$TARGET_NAME")/submitted/"  # User submissions

print_links "YouTube" \
    "https://www.youtube.com/results?search_query=$(url_encode "$TARGET_NAME")" \
    "https://www.youtube.com/user/$(url_encode "$TARGET_NAME")/playlists" \
    "https://www.youtube.com/results?search_query=$(url_encode "$TARGET_NAME")&sp=EgIQAw%253D%253D" \
    "https://www.youtube.com/results?search_query=$(url_encode "$TARGET_NAME")&sp=EgIYAw%253D%253D" \
    "https://www.youtube.com/c/$(url_encode "$TARGET_NAME")"  # Channel link

print_links "Pinterest" \
    "https://www.pinterest.com/search/pins/?q=$(url_encode "$TARGET_NAME")" \
    "https://www.pinterest.com/search/boards/?q=$(url_encode "$TARGET_NAME")" \
    "https://www.pinterest.com/$(url_encode "$TARGET_NAME")/" \
    "https://www.pinterest.com/$(url_encode "$TARGET_NAME")/pins/"  # User pins

print_links "Snapchat" \
    "https://www.snapchat.com/add/$(url_encode "$TARGET_NAME")" \
    "https://www.snapchat.com/discover/$(url_encode "$TARGET_NAME")" \
    "https://www.snapchat.com/discover/$(url_encode "$TARGET_NAME")/stories"  # Stories link

print_links "Tumblr" \
    "https://www.tumblr.com/search/$(url_encode "$TARGET_NAME")" \
    "https://www.tumblr.com/blogs/$(url_encode "$TARGET_NAME")" \
    "https://www.tumblr.com/tagged/$(url_encode "$TARGET_NAME")"  # Tagged posts

print_links "Discord" \
    "https://discord.com/invite/$(url_encode "$TARGET_NAME")" \
    "https://discordservers.com/search?q=$(url_encode "$TARGET_NAME")" \
    "https://discord.me/search?q=$(url_encode "$TARGET_NAME")"  # Discord.me search

print_links "GitHub" \
    "https://github.com/search?q=$(url_encode "$TARGET_NAME")" \
    "https://github.com/$(url_encode "$TARGET_NAME")" \
    "https://github.com/search?q=$(url_encode "$TARGET_NAME")&type=repositories" \
    "https://gist.github.com/search?q=$(url_encode "$TARGET_NAME")" \
    "https://github.com/$(url_encode "$TARGET_NAME")/followers"  # Followers link

# Custom Queries
print_links "Custom $CUSTOM_NAME" \
    "https://www.facebook.com/search/top/?q=$(url_encode "$CUSTOM_NAME")" \
    "https://twitter.com/search?q=$(url_encode "$CUSTOM_NAME")" \
    "https://www.linkedin.com/search/results/people/?keywords=$(url_encode "$CUSTOM_NAME")" \
    "https://www.instagram.com/$(url_encode "$CUSTOM_NAME")/" \
    "https://www.reddit.com/user/$(url_encode "$CUSTOM_NAME")/"\
    "https://t.me/$(url_encode "$CUSTOM_NAME")"

echo