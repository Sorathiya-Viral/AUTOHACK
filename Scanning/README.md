# Copyright by Sye@2025

## Network Scanning Modules Automatoin Setup

#### 1. User Input
- Prompt for target IP/domain
- List of scanning techniques with checkboxes for user selection

#### 2. Scanning Techniques Overview

**A. Host Discovery**
- ARP Ping Scan: `nmap -sn -PR <target>`
- UDP Ping Scan: `nmap -sn -PU <target>`
- ICMP ECHO Ping Scan: `nmap -sn -PE <target>`
- ICMP Timestamp Ping Scan: `nmap -sn -PP <target>`
- ICMP Address Mask Ping Scan: `nmap -sn -PM <target>`
- TCP SYN Ping Scan: `nmap -sn -PS <target>`
- TCP ACK Ping Scan: `nmap -sn -PA <target>`
- IP Protocol Ping Scan: `nmap -sn -PO <target>`
- ICMP ECHO Ping Sweep: `nmap -sn <target_range>`

**B. Port & Service Discovery**
- TCP Connect/Full-Open Scan: `nmap -sT -vv <target>`
- Stealth Scan (Half-Open Scan): `nmap -sS -vv <target>`
- Inverse TCP Flag Scan: `nmap -sX -vv <target>`
- TCP Maimon Scan: `nmap -sM -vv <target>`
- ACK Flag Probe Scan: `nmap -sA -vv <target>`
- IDLE/IPID Header Scan: `nmap -Pn -vv -p- -sI <zombie_ip> <target>`
- UDP Scan: `nmap -sU -vv <target>`
- SCTP INIT Scan: `nmap -sY -vv <target>`
- SSDP and List Scan: `nmap -sL -vv <target>`
- IPv6 Scan: `nmap -6 -vv <target>`
- Service Version Discovery: `nmap -sV -vv <target>`

**C. Scanning Beyond Firewall & IDS/IPS**
- SYN/FIN Scanning using IP Fragments: `nmap -sS -T4 -A -f -vv <target>`
- Source Port Manipulation: `nmap -g <port> <target>`
- IP Address Decoy: `nmap -D RND:10 <target>`
- MAC Address Spoofing: `nmap -sT -Pn -vv --spoof-mac <mac> <target>`
- Randomizing Host Order: `nmap --randomize-hosts <target>`
- Sending Bad Checksums: `nmap --badsum <target>`

**D. OS Detection**
- Nmap OS Detection: `nmap -O <target>`
- NSE Script for OS Discovery: `nmap -sC --script smb-os-discovery <target>`
- IPv6 OS Detection: `nmap -6 -O <target>`

**E. Advanced Scanning**
- AI-based techniques (custom scripts or tools)
- Custom scripts for specific vulnerabilities or scenarios

#### 3. Script Structure
- **Function Definitions**: Create functions for each scanning technique
- **User Selection Handling**: Logic to handle user input and execute selected scans
- **Execution Flow**: Sequential execution of selected scans

#### 4. User-Friendly Features
- Checkbox selection for scanning techniques
- Progress indicators for long-running scans
- Error handling and feedback for users
- Output logging to save scan results

#### 5. Testing and Validation
- Test the script with various inputs to ensure expected behavior
- Validate the output of each scanning technique
- Ensure graceful handling of invalid inputs
