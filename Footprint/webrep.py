# Footprint/webrep.py

# Description   : This script fetches and parses web page data from Netcraft for a specified domain, handling HTTP 403 errors with an exponential backoff strategy to avoid being blocked.
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 1.0
# Date          : 15-Jun-2024

import requests
from bs4 import BeautifulSoup
import time

def fetch_data_with_requests(url):
    # Set headers to mimic a real browser
    headers = {
    'User -Agent': 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.6.1 Safari/605.1.15',
    'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
    'Accept-Language': 'en-US,en;q=0.5',
    'Accept-Encoding': 'gzip, deflate, br',
    'Referer': 'https://www.google.com/',
    'Connection': 'keep-alive',
    'DNT': '1',  # Do Not Track Request Header
    'Upgrade-Insecure-Requests': '1',
    'Cache-Control': 'max-age=0'
    }
    
    # Create a session
    session = requests.Session()
    
    # Function to fetch data with exponential backoff
    def fetch_with_backoff(url, headers, max_retries=5):
        retry_delay = 1  # Initial delay in seconds
        for attempt in range(max_retries):
            response = session.get(url, headers=headers)
            if response.status_code == 403:
                print(f'403 Forbidden! Retrying in {retry_delay} seconds...')
                time.sleep(retry_delay)
                retry_delay = min(retry_delay * 2, 60)  # Exponential backoff with a cap
            else:
                return response.text
        raise Exception("Maximum retry attempts reached")

    try:
        # Fetch the data
        html = fetch_with_backoff(url, headers)
        # Parse the HTML content
        soup = BeautifulSoup(html, 'html.parser')
        print(soup.title.string if soup.title else 'No title found')
        
        # Example: Extract and print all paragraphs
        paragraphs = soup.find_all('p')
        for p in paragraphs:
            print(p.get_text())
            
    except requests.exceptions.RequestException as e:
        print(f"Request error occurred: {e}")

# Example usage
if __name__ == "__main__":
    # Replace with the desired Netcraft URL for the domain you want to query
    domain_to_query = "https://google.com"  # Change this to the domain you want to check
    netcraft_url = f"https://sitereport.netcraft.com/?url={domain_to_query}"
    print(f"Querying domain: {domain_to_query}")
    print(f"Netcraft URL: {netcraft_url}")
    fetch_data_with_requests(netcraft_url)