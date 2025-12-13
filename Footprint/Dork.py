# Footprint/Dork.py

# Description   : This script performs Google dorking based on a target name and domain, generating various search queries to find sensitive information.It supports multiple search engines and allows saving the generated queries to a JSON file.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.0
# Date          : 10-Jun-2024


# Import necessary modules
import json
import sys
import argparse
import logging
import urllib.parse
import time
from pathlib import Path
import os

RED = "\033[31m"
GREEN = "\033[32m"
YELLOW = "\033[33m"
BLUE = "\033[34m"
CYAN = "\033[36m"
RESET = "\033[0m"
BRACKET_COLOR = "\033[35m"  # Color for the brackets

# Logging
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(message)s', datefmt='%d-%m-%Y %H:%M:%S')

def format_query(search_engine, query):
    encoded_query = urllib.parse.quote(query)  # URL-encode the query
    if search_engine == "google":
        return f"https://www.google.com/search?q={encoded_query}"
    elif search_engine == "bing":
        return f"https://www.bing.com/search?q={encoded_query}"
    elif search_engine == "duckduckgo":
        return f"https://duckduckgo.com/?q={encoded_query}"
    else:
        logging.error(f"Unsupported search engine '{search_engine}'. Defaulting to Google.")
        return f"https://www.google.com/search?q={encoded_query}"

def perform_google_dorking(target_name, domain, search_engine):
    if not target_name or not domain:
        logging.error("Target name and domain must be provided.")
        return

    # Define queries
    basic_queries = [
        f"site:{domain} {target_name}",
        f"intitle:\"{target_name}\" site:{domain}",
        f"inurl:\"{domain}\" {target_name}",
        f"filetype:pdf \"{target_name}\" site:{domain}",
        f"filetype:xls \"{target_name}\" site:{domain}",
        f"\"{target_name}\" VOIP site:{domain}",
        f"\"{target_name}\" VPN site:{domain}",
        f"cache:{domain}",
        f"link:{domain}",
        f"related:{domain}",
        f"info:{domain}",
        f"\"{target_name}\" \"sensitive information\" site:{domain}",
        f"\"{target_name}\" \"credentials\" site:{domain}",
        f"\"{target_name}\" \"email\" site:{domain}",
        f"\"{target_name}\" \"contact\" site:{domain}",
        f"\"{target_name}\" \"leak\" site:{domain}",
        f"\"{target_name}\" \"data breach\" site:{domain}",
        f"\"{target_name}\" \"exposed\" site:{domain}",
        f"\"{target_name}\" \"login\" site:{domain}",
        f"\"{target_name}\" \"password\" site:{domain}",
        f"\"{target_name}\" \"profile\" site:{domain}",
        f"\"{target_name}\" \"information\" site:{domain}",
        f"\"{target_name}\" \"details\" site:{domain}",
        f"allintitle:\"{target_name}\" site:{domain}",
        f"allinurl:\"{target_name}\" site:{domain}",
        f"index of /{target_name} site:{domain}",
        f"\"{target_name}\" intext:\"login\" site:{domain}",
        f"\"{target_name}\" intext:\"admin\" site:{domain}",
        f"\"{target_name}\" intext:\"password\" site:{domain}",
        f"\"{target_name}\" intext:\"confidential\" site:{domain}",
        f"\"{target_name}\" intext:\"private\" site:{domain}",
        f"\"{target_name}\" intext:\"secret\" site:{domain}",
        f"\"{target_name}\" intext:\"backup\" site:{domain}",
        f"\"{target_name}\" intext:\"voip\" site:{domain}",
        f"allinanchor:\"{target_name}\" site:{domain}",
        f"inanchor:\"{target_name}\" site:{domain}",
        f"filetype:doc \"{target_name}\" site:{domain}",
        f"filetype:txt \"{target_name}\" site:{domain}",
        f"\"{target_name}\" intext:\"exposed\" site:{domain}",
        f"\"{target_name}\" intext:\"vulnerable\" site:{domain}",
        f"\"{target_name}\" intext:\"leak\" site:{domain}",
        f"\"{target_name}\" intext:\"breach\" site:{domain}",
        f"\"{target_name}\" intext:\"data\" site:{domain}",
        f"\"{target_name}\" intext:\"information\" site:{domain}",
        f"\"{target_name}\" intext:\"details\" site:{domain}",
        f"\"{target_name}\" intext:\"login\" site:{domain}",
        f"\"{target_name}\" intext:\"admin\" site:{domain}",
        f"\"{target_name}\" intext:\"password\" site:{domain}",
        f"\"{target_name}\" intext:\"confidential\" site:{domain}",
        f"\"{target_name}\" intext:\"private\" site:{domain}",
        f"\"{target_name}\" intext:\"secret\" site:{domain}",
        f"\"{target_name}\" intext:\"backup\" site:{domain}",
        f"\"{target_name}\" intext:\"voip\" site:{domain}",
    ]

    advanced_queries = [
        f"site:{domain} filetype:pdf {target_name}",
        f"site:{domain} filetype:xls {target_name}",
        f"site:{domain} filetype:doc {target_name}",
        f"site:{domain} filetype:txt {target_name}",
        f"site:{domain} intitle:\"{target_name}\"",
        f"site:{domain} inurl:\"{target_name}\"",
        f"site:{domain} intext:\"{target_name}\"",
        f"site:{domain} allintitle:\"{target_name}\"",
        f"site:{domain} allinurl:\"{target_name}\"",
        f"site:{domain} allintext:\"{target_name}\"",
        f"site:{domain} filetype:pdf intitle:\"{target_name}\"",
        f"site:{domain} filetype:xls intitle:\"{target_name}\"",
        f"site:{domain} filetype:doc intitle:\"{target_name}\"",
        f"site:{domain} filetype:txt intitle:\"{target_name}\"",
        f"site:{domain} filetype:pdf inurl:\"{target_name}\"",
        f"site:{domain} filetype:xls inurl:\"{target_name}\"",
        f"site:{domain} filetype:doc inurl:\"{target_name}\"",
        f"site:{domain} filetype:txt inurl:\"{target_name}\"",
        f"site:{domain} filetype:pdf intext:\"{target_name}\"",
        f"site:{domain} filetype:xls intext:\"{target_name}\"",
        f"site:{domain} filetype:doc intext:\"{target_name}\"",
        f"site:{domain} filetype:txt intext:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:pdf OR filetype:xls OR filetype:doc OR filetype:txt",
        f"site:{domain} {target_name} intitle:\"{target_name}\" OR inurl:\"{target_name}\" OR intext:\"{target_name}\"",
        f"site:{domain} {target_name} allintitle:\"{target_name}\" OR allinurl:\"{target_name}\" OR allintext:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:pdf AND intitle:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:xls AND intitle:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:doc AND intitle:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:txt AND intitle:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:pdf AND inurl:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:xls AND inurl:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:doc AND inurl:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:txt AND inurl:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:pdf AND intext:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:xls AND intext:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:doc AND intext:\"{target_name}\"",
        f"site:{domain} {target_name} filetype:txt AND intext:\"{target_name}\"",
    ]

    vpn_queries = [
        f"\"{target_name}\" VPN site:{domain}",
        f"\"{target_name}\" intext:\"VPN\" site:{domain}",
        f"\"{target_name}\" inurl:\"vpn\" site:{domain}",
    ]

    ftp_queries = [
        f"\"{target_name}\" FTP site:{domain}",
        f"\"{target_name}\" intext:\"FTP\" site:{domain}",
        f"\"{target_name}\" inurl:\"ftp\" site:{domain}",
    ]

    # Combine all queries
    all_queries = {
        "Basic Queries": basic_queries,
        "Advanced Queries": advanced_queries,
        "VPN Queries": vpn_queries,
        "FTP Queries": ftp_queries,
    }

    full_links = []
    
    print(f"\n{YELLOW}[+] Dorking Queries ⬎{RESET}")
    # Print and collect links
    for section, queries in all_queries.items():
        print(f"{CYAN}\n{section} :\n{RESET}")
        for query in queries:
            full_link = format_query(search_engine, query)
            print(f"{BRACKET_COLOR}[*]{YELLOW} ~ {RESET}{full_link}")
            # print(full_link)
            full_links.append(full_link)
            time.sleep(0.05)  # Delay for better readability

    # Ask user if they want to save the links
    save_links = input("\nDo you want to save these links to a file ? (yes/no): ").strip().lower()
    if save_links == 'yes':
        try:
            # Remove whitespaces from target_name and domain for filename
            safe_target_name = target_name.replace(" ", "_")
            safe_domain = domain.replace(" ", "_")
            # output_file = f'Output/{target_name}_{domain}_dork_queries.json'
            output_file = Path.home() / "Output" / f"{safe_target_name}_{safe_domain}_dork_queries.json"
            with open(output_file, 'w') as f:
                json.dump({"queries": full_links}, f, indent=4)
            logging.info(f"Queries saved to {output_file} with {len(full_links)} queries.")
            print("")
        except PermissionError:
            logging.error(f"Permission denied when trying to write to {output_file}")
            print("")
        except IOError as e:
            logging.error(f"An I/O error occurred when trying to write to {output_file}: {e}")
            print("")
    else:
        logging.info("No links were saved.")
        print("")

if __name__ == "__main__":
    # Ensure the Output directory exists
    home_output_dir = Path.home() / "Output"
    home_output_dir.mkdir(parents=True, exist_ok=True)

    # Parse command-line arguments
    parser = argparse.ArgumentParser(description='Perform Google dorking for a target name and domain.')
    parser.add_argument('target_name', help='The target name to search for.')
    parser.add_argument('domain', help='The domain to search in.')
    parser.add_argument('search_engine', help='The search engine to use.', choices=['google', 'bing', 'duckduckgo'])
    args = parser.parse_args()

    # Call the function without passing the output_file argument
    perform_google_dorking(args.target_name, args.domain, args.search_engine)
