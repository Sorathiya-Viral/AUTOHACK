# Footprint/Dork.py

# Description   : This script performs Google dorking based on a target name and domain, generating various search queries to find sensitive information.It supports multiple search engines and allows saving the generated queries to a JSON file.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.1 (Expanded Passive Intelligence)
# Date          : 30-Sep-2026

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
BRACKET_COLOR = "\033[35m"

# Logging
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(message)s', datefmt='%d-%m-%Y %H:%M:%S')

def format_query(search_engine, query):
    encoded_query = urllib.parse.quote(query)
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

    # --- ORIGINAL BASIC QUERIES ---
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

    # --- ORIGINAL ADVANCED QUERIES ---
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

    # --- ORIGINAL VPN & FTP QUERIES ---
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

# --- 1. CLOUD STORAGE & OBJECT REPOSITORIES ---
    cloud_queries = [
        f"site:s3.amazonaws.com \"{target_name}\"",
        f"site:s3.amazonaws.com \"{domain}\"",
        f"site:blob.core.windows.net \"{target_name}\"",
        f"site:blob.core.windows.net \"{domain}\"",
        f"site:storage.googleapis.com \"{target_name}\"",
        f"site:storage.googleapis.com \"{domain}\"",
        f"site:digitaloceanspaces.com \"{target_name}\"",
        f"site:digitaloceanspaces.com \"{domain}\"",
        f"site:firebaseio.com \"{target_name}\"",
        f"site:firebaseio.com \"{domain}\"",
        f"site:supabase.co \"{target_name}\"",
        f"site:supabase.co \"{domain}\"",
        f"site:s3.wasabisys.com \"{target_name}\"",
        f"site:backblazeb2.com \"{target_name}\"",
        f"site:aliyuncs.com \"{target_name}\"",
        f"site:amazonaws.com inurl:{target_name}",
        f"site:amazonaws.com inurl:{domain}",
    ]

    # --- 2. SUBDOMAINS, STAGING & PRE-PRODUCTION ASSETS ---
    staging_queries = [
        f"site:{domain} inurl:dev",
        f"site:{domain} inurl:development",
        f"site:{domain} inurl:staging",
        f"site:{domain} inurl:stage",
        f"site:{domain} inurl:test",
        f"site:{domain} inurl:testing",
        f"site:{domain} inurl:uat",
        f"site:{domain} inurl:qa",
        f"site:{domain} inurl:beta",
        f"site:{domain} inurl:sandbox",
        f"site:{domain} inurl:demo",
        f"site:{domain} inurl:internal",
        f"site:{domain} inurl:portal",
        f"site:{domain} inurl:corp",
        f"site:{domain} inurl:vpn",
        f"site:{domain} inurl:api",
        f"site:{domain} inurl:v1 OR inurl:v2 OR inurl:v3",
        f"site:*.{domain} -www.{domain}",
    ]

    # --- 3. REPOSITORIES, CI/CD & PUBLIC CODE ASSETS ---
    code_repo_queries = [
        f"site:github.com \"{target_name}\"",
        f"site:github.com \"{domain}\"",
        f"site:github.com \"{domain}\" (password | secret | token | key | credentials)",
        f"site:github.com \"{domain}\" (filename:.env | filename:.npmrc | filename:id_rsa)",
        f"site:gitlab.com \"{target_name}\"",
        f"site:gitlab.com \"{domain}\"",
        f"site:gitlab.com \"{domain}\" (password | secret | token | key)",
        f"site:bitbucket.org \"{target_name}\"",
        f"site:bitbucket.org \"{domain}\"",
        f"site:pastebin.com \"{target_name}\"",
        f"site:pastebin.com \"{domain}\"",
        f"site:gist.github.com \"{domain}\"",
        f"site:hub.docker.com \"{target_name}\"",
        f"site:hub.docker.com \"{domain}\"",
        f"site:npmjs.com \"{target_name}\"",
        f"site:pypi.org \"{target_name}\"",
    ]

    # --- 4. API DOCUMENTATION & INTERFACES ---
    api_queries = [
        f"site:{domain} inurl:swagger-ui",
        f"site:{domain} inurl:swagger.json",
        f"site:{domain} inurl:api-docs",
        f"site:{domain} inurl:openapi.json",
        f"site:{domain} inurl:redoc",
        f"site:{domain} inurl:graphiql",
        f"site:{domain} inurl:graphql",
        f"site:postman.com/workspaces \"{target_name}\"",
        f"site:postman.com/workspaces \"{domain}\"",
        f"site:readme.io \"{target_name}\"",
        f"site:{domain} intitle:\"API Documentation\"",
    ]

    # --- 5. WORKSPACE, COLLABORATION & SHARED DOCUMENTS ---
    collab_queries = [
        f"site:trello.com \"{target_name}\"",
        f"site:trello.com \"{domain}\"",
        f"site:atlassian.net \"{target_name}\"",
        f"site:atlassian.net \"{domain}\"",
        f"site:notion.site \"{target_name}\"",
        f"site:notion.site \"{domain}\"",
        f"site:docs.google.com \"{target_name}\"",
        f"site:docs.google.com/spreadsheets \"{target_name}\" OR \"{domain}\"",
        f"site:drive.google.com \"{target_name}\" OR \"{domain}\"",
        f"site:sharepoint.com \"{target_name}\" OR \"{domain}\"",
        f"site:slack.com \"{target_name}\"",
        f"site:miro.com \"{target_name}\"",
        f"site:asana.com \"{target_name}\"",
        f"site:zendesk.com \"{target_name}\"",
        f"site:box.com \"{target_name}\" OR \"{domain}\"",
        f"site:dropbox.com/s \"{target_name}\" OR \"{domain}\"",
    ]

    # --- 6. SERVER TELEMETRY, LOGS & DIAGNOSTIC ENDPOINTS ---
    telemetry_queries = [
        f"site:{domain} inurl:robots.txt",
        f"site:{domain} inurl:sitemap.xml",
        f"site:{domain} inurl:security.txt",
        f"site:{domain} inurl:\"/.well-known/\"",
        f"site:{domain} inurl:server-status",
        f"site:{domain} inurl:server-info",
        f"site:{domain} inurl:phpinfo.php",
        f"site:{domain} inurl:info.php",
        f"site:{domain} inurl:status.json",
        f"site:{domain} inurl:elmah.axd",
        f"site:{domain} inurl:trace.axd",
        f"site:{domain} inurl:actuator",
        f"site:{domain} inurl:actuator/env",
        f"site:{domain} inurl:actuator/health",
        f"site:{domain} intext:\"Index of /\" (inurl:logs | inurl:log)",
        f"site:{domain} intext:\"Fatal error:\" OR intext:\"Stack trace:\"",
        f"site:{domain} intext:\"syntax error\" OR intext:\"uncaught exception\"",
    ]

    # --- 7. BACKUPS, ARCHIVES & CONFIGURATION RESIDUE ---
    backup_residue_queries = [
        f"site:{domain} filetype:sql",
        f"site:{domain} filetype:dump",
        f"site:{domain} filetype:bak",
        f"site:{domain} filetype:old",
        f"site:{domain} filetype:backup",
        f"site:{domain} filetype:tar",
        f"site:{domain} filetype:gz",
        f"site:{domain} filetype:zip",
        f"site:{domain} filetype:rar",
        f"site:{domain} filetype:7z",
        f"site:{domain} filetype:conf",
        f"site:{domain} filetype:config",
        f"site:{domain} filetype:ini",
        f"site:{domain} filetype:yaml OR filetype:yml",
        f"site:{domain} filetype:json \"{target_name}\"",
        f"site:{domain} filetype:xml \"{target_name}\"",
        f"site:{domain} filetype:log \"error\" OR \"debug\"",
    ]

    # --- 8. EXECUTIVE, WORKFORCE & CORPORATE INTELLIGENCE ---
    org_intel_queries = [
        f"site:sec.gov \"{target_name}\"",
        f"site:sec.gov/edgar \"{target_name}\"",
        f"site:crunchbase.com/organization \"{target_name}\"",
        f"site:pitchbook.com \"{target_name}\"",
        f"site:zoominfo.com/c \"{target_name}\"",
        f"site:glassdoor.com \"{target_name}\"",
        f"site:patents.google.com \"{target_name}\"",
        f"site:{domain} filetype:pdf \"organizational chart\"",
        f"site:{domain} filetype:pdf \"annual report\"",
        f"site:{domain} intitle:\"staff directory\" OR intitle:\"employee directory\"",
        f"site:{domain} inurl:executive-team OR inurl:leadership OR inurl:board-of-directors",
    ]

    all_queries = {
        "Basic Queries": basic_queries,
        "Advanced Queries": advanced_queries,
        "VPN & Network Queries": vpn_queries,
        "FTP Queries": ftp_queries,
        "Cloud Storage & Buckets (S3, Azure, GCP, DigitalOcean)": cloud_queries,
        "Subdomains, Staging & Pre-Production Assets": staging_queries,
        "Code Repositories & CI/CD (GitHub, GitLab, DockerHub)": code_repo_queries,
        "API Gateways & Schema Documentation": api_queries,
        "Collaboration & Workspaces (Jira, Notion, Trello, Drive)": collab_queries,
        "Server Telemetry, Diagnostics & Actuator Endpoints": telemetry_queries,
        "Backups, Archives & Configuration Residue": backup_residue_queries,
        "Corporate, Executive & Workforce Intelligence": org_intel_queries,
    }

    full_links = []
    
    print(f"\n{YELLOW}[+] Dorking Queries Generated ⬎{RESET}")
    # Print and collect links
    for section, queries in all_queries.items():
        print(f"{CYAN}\n{section} :\n{RESET}")
        for query in queries:
            full_link = format_query(search_engine, query)
            print(f"{BRACKET_COLOR}[*]{YELLOW} ~ {RESET}{full_link}")
            full_links.append(full_link)
            time.sleep(0.05)  # Delay for better readability

    # Ask user if they want to save the links
    print("\n")
    save_links = input("Do you want to save these links to a file ? (yes/no): ").strip().lower()
    if save_links == 'yes':
        try:
            # Remove whitespaces from target_name and domain for filename
            safe_target_name = target_name.replace(" ", "_")
            safe_domain = domain.replace(" ", "_")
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

    # Call the function
    perform_google_dorking(args.target_name, args.domain, args.search_engine)