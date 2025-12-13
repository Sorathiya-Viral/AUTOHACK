# Footprint/Weblink.py

# Description   : This script generates a comprehensive list of web service links for a given domain and target name, covering security tools, MXToolbox queries, Netcraft queries, and business intelligence platforms. It formats the output with colors for better readability and allows saving the links to a JSON file.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.0
# Date          : 12-Jun-2024

import json
import urllib.parse
import logging
from pathlib import Path
import os
import argparse
import time  # Import the time module for sleep functionality

# Color codes for terminal output
RED = "\033[31m"
GREEN = "\033[32m"
YELLOW = "\033[33m"
BLUE = "\033[34m"
CYAN = "\033[36m"
RESET = "\033[0m"
BRACKET_COLOR = "\033[35m"  # Color for the brackets
TILDE_COLOR = "\033[33m"     # Color for the tilde

# Logging configuration
logging.basicConfig(level=logging.INFO, format='%(asctime)s - %(message)s', datefmt='%d-%m-%Y %H:%M:%S')

# Function to encode URL parameters
def encode_param(param):
    return urllib.parse.quote(param)

# Function to print links with a delay
def print_links(category_name, links, delay=0.05):
    print(f"\n{CYAN}{category_name}{RESET}\n")
    for link in links:
        field_name = link.split(':', 1)[0].strip()
        url = link.split(':', 1)[1].strip()
        print(f"{BRACKET_COLOR}[ {field_name} ]{TILDE_COLOR} ~ {RESET}{url}")
        time.sleep(delay)  # Add a delay between printing each link

# Function to generate links based on domain and target name
def generate_links(domain_name, target_name):
    full_links = []

    # Security Tools
    security_tools = [
        f"Security Headers: https://securityheaders.com/?q={domain_name}",
        f"SSL Labs: https://www.ssllabs.com/ssltest/analyze.html?d={domain_name}",
        f"CentralOps: https://centralops.net/co/DomainDossier"
    ]
    full_links.extend(security_tools)

    # MXToolbox Domain Queries
    mx_domain_queries = [
        f"BlackList: https://mxtoolbox.com/SuperTool.aspx?action=blacklist%3a{domain_name}&run=toolpage",
        f"DMARC: https://mxtoolbox.com/SuperTool.aspx?action=dmarc%3a{domain_name}&run=toolpage",
        f"SMTP: https://mxtoolbox.com/SuperTool.aspx?action=smtp%3a{domain_name}&run=toolpage",
        f"DNS KEY: https://mxtoolbox.com/SuperTool.aspx?action=dnskey%3a{domain_name}&run=networktools",
        f"IPV6 A: https://mxtoolbox.com/SuperTool.aspx?action=aaaa%3a{domain_name}&run=networktools",
        f"Cert: https://mxtoolbox.com/SuperTool.aspx?action=cert%3a{domain_name}&run=networktools",
        f"Location: https://mxtoolbox.com/SuperTool.aspx?action=loc%3a{domain_name}&run=networktools",
        f"IPSecKey: https://mxtoolbox.com/SuperTool.aspx?action=ipseckey%3a{domain_name}&run=networktools",
        f"RRSIG: https://mxtoolbox.com/SuperTool.aspx?action=rrsig%3a{domain_name}&run=networktools",
        f"NSEC: https://mxtoolbox.com/SuperTool.aspx?action=nsec%3a{domain_name}&run=networktools",
        f"DS: https://mxtoolbox.com/SuperTool.aspx?action=ds%3a{domain_name}&run=networktools",
        f"NSECPARAM: https://mxtoolbox.com/SuperTool.aspx?action=nsec3param%3a{domain_name}&run=networktools",
        f"BIMI: https://mxtoolbox.com/SuperTool.aspx?action=bimi%3a{domain_name}&run=networktools",
        f"MTA-STS: https://mxtoolbox.com/SuperTool.aspx?action=mta-sts%3a{domain_name}&run=networktools",
    ]
    full_links.extend(mx_domain_queries)

    # MXToolbox Record Queries
    mx_record_queries = [
        f"MX Lookup: https://mxtoolbox.com/SuperTool.aspx?action=mx%3a{domain_name}&run=toolpage",
        f"A: https://mxtoolbox.com/SuperTool.aspx?action=a%3a{domain_name}&run=toolpage",
        f"WHOIS: https://mxtoolbox.com/SuperTool.aspx?action=whois%3a{domain_name}&run=networktools",
        f"DNS: https://mxtoolbox.com/SuperTool.aspx?action=dns%3a{domain_name}&run=networktools",
        f"SPF: https://mxtoolbox.com/SuperTool.aspx?action=spf%3a{domain_name}&run=networktools",
        f"CNAME: https://mxtoolbox.com/SuperTool.aspx?action=cname%3a{domain_name}&run=networktools",
        f"TXT: https://mxtoolbox.com/SuperTool.aspx?action=txt%3a{domain_name}&run=networktools",
        f"SOA: https://mxtoolbox.com/SuperTool.aspx?action=soa%3a{domain_name}&run=networktools",
        f"PTR: https://mxtoolbox.com/SuperTool.aspx?action=ptr%3a{domain_name}&run=networktools",
        f"NS Server A: https://mxtoolbox.com/Supertool.aspx?action=a:{domain_name}:all"
    ]
    full_links.extend(mx_record_queries)

    # MXToolbox IP Queries
    mx_ip_queries = [
        f"ASN: https://mxtoolbox.com/SuperTool.aspx?action=asn%3a142.250.31.100&run=networktools",
        f"TCP PORT: https://mxtoolbox.com/SuperTool.aspx?action=tcp%3a142.250.31.100%3A80&run=networktools",
        f"ARIN: https://mxtoolbox.com/SuperTool.aspx?action=arin%3a142.250.31.100&run=networktools"
    ]
    full_links.extend(mx_ip_queries)

    # MXToolbox Utilities
    utilities_queries = [
        f"Subnet Calc: https://mxtoolbox.com/SubnetCalculator.aspx",
        f"Domain Health: https://mxtoolbox.com/emailhealth/{domain_name}/",
        f"Supertool: https://mxtoolbox.com/NetworkTools.aspx",
        f"MYIP: https://mxtoolbox.com/whatismyip/",
        f"HTTP: https://mxtoolbox.com/SuperTool.aspx?action=http%3a{domain_name}&run=networktools",
        f"HTTPS: https://mxtoolbox.com/SuperTool.aspx?action=https%3a{domain_name}&run=networktools",
        f"PING: https://mxtoolbox.com/SuperTool.aspx?action=ping%3a{domain_name}&run=networktools",
        f"Traceroute: https://mxtoolbox.com/SuperTool.aspx?action=trace%3a{domain_name}&run=networktools"
    ]
    full_links.extend(utilities_queries)

    # Netcraft Queries
    netcraft_queries = [
        f"Site Report (HTTP): https://sitereport.netcraft.com/?url=http://{domain_name}",
        f"Site Report (HTTPS): https://sitereport.netcraft.com/?url=https://{domain_name}",
        f"Site Contains: https://searchdns.netcraft.com/?restriction=site+contains&host={domain_name}&position=limited",
        f"Subdomains Contained: https://searchdns.netcraft.com/?restriction=subdomain+matches&host={domain_name}&position=limited",
        f"Ends With: https://searchdns.netcraft.com/?restriction=site+ends+with&host={domain_name}&position=limited",
        f"Starts With: https://searchdns.netcraft.com/?restriction=site+starts+with&host={domain_name}&position=limited",
        f"Top Sites: https://trends.netcraft.com/topsites",
        f"Top Cybercrime Countries: https://trends.netcraft.com/cybercrime/countries"
    ]
    full_links.extend(netcraft_queries)

    # Business Intelligence and Job Platforms
    business_intelligence_queries = [
        f"Spokeo: https://www.spokeo.com/search?q={target_name}",
        f"Dice: https://www.dice.com/jobs?q={target_name}",
        f"LinkedIn: https://www.linkedin.com/search/results/people/?keywords={target_name}",
        f"ZipRecruiter: https://www.ziprecruiter.com/candidate/search?search={target_name}",
        f"Monster: https://www.monster.com/jobs/search/?q={target_name}",
        f"USAjobs: https://www.usajobs.gov/Search/Results?Keyword={target_name}",
        f"Business Wire: https://www.businesswire.com/portal/site/home/search/?q={target_name}",
        f"Marketwatch: https://www.marketwatch.com/investing/stock/{target_name}",
        f"SEC GOV: https://www.sec.gov/search-filings",
        f"TWST: https://www.twst.com/?s={target_name}",
        f"Euromonitor: https://www.euromonitor.com/search?term={target_name}",
        f"USPTO TM Search: https://tmsearch.uspto.gov/search/search-information",
        f"SimilarWeb: https://www.similarweb.com/website/{domain_name}",
        f"Google Finance: https://www.google.com/finance/",
        f"Neil Patel Traffic Analyzer: https://app.neilpatel.com/en/traffic_analyzer/overview/?domain={domain_name}&lang=en",
        f"Gephi: https://gephi.org/",
        f"Social Searcher: https://www.social-searcher.com/google-social-search/?q={target_name}",
        f"Wayback Machine: https://web.archive.org/web/20250000000000*/{domain_name}",
        f"Wayback Machine (latest): https://web.archive.org/web/{domain_name}",
        f"VirusTotal Domain: https://www.virustotal.com/gui/domain/{domain_name}",
        f"VirusTotal Search: https://www.virustotal.com/gui/search/{domain_name}"
    ]
    full_links.extend(business_intelligence_queries)

    # Print all links by category
    print(f"\n\n{YELLOW}[+] Important Weblinks ⬎ {RESET}\n\n")
    print_links("Security Tools", security_tools)
    print_links("MXToolbox Domain Queries", mx_domain_queries)
    print_links("MXToolbox Record Queries", mx_record_queries)
    print_links("MXToolbox IP Queries", mx_ip_queries)
    print_links("MXToolbox Utilities", utilities_queries)
    print_links("Netcraft Queries", netcraft_queries)
    print_links("Business Intelligence and Job Platforms", business_intelligence_queries)

    return full_links

if __name__ == "__main__":
    # Ensure the Output directory exists
    # os.makedirs('Output', exist_ok=True)
    home_output_dir = Path.home() / "Output"
    home_output_dir.mkdir(parents=True, exist_ok=True)

    # Argument parser for command-line arguments, ensuring required arguments are provided
    parser = argparse.ArgumentParser(description='Generate web service links for a given domain and target name.')
    parser.add_argument('domain_name', type=str, help='The domain name (e.g., example.com)')
    parser.add_argument('target_name', type=str, help='The target name (e.g., John Doe)')
    args = parser.parse_args()
    
    # Check if the required arguments are provided
    if not args.domain_name or not args.target_name:
        logging.error("Both domain_name and target_name are required.")
        parser.print_help()
        exit(1)

    # Generate links using command-line arguments after validation
    links = generate_links(encode_param(args.domain_name), encode_param(args.target_name))

    # Optionally save links to a file
    save_links = input("\nDo you want to save these links to a file? (yes/no): ").strip().lower()
    if save_links == 'yes':

        # Remove whitespaces from target_name and domain_name for filename
        safe_target_name = args.target_name.replace(" ", "_")
        safe_domain_name = args.domain_name.replace(" ", "_")

        # output_file = f'Output/{args.target_name}_{args.domain_name}_weblinks.json'
        output_file = Path.home() / "Output" / f"{safe_target_name}_{safe_domain_name}_weblinks.json"
        with open(output_file, 'w') as f:
            json.dump({"links": links}, f, indent=4)
            logging.info(f"Links saved to {output_file} with {len(links)} links.")
    else:
        logging.info("No links were saved.")