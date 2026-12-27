#!/usr/bin/env bash
# Scanning/NATScanPro.sh
# Description   : Advanced Network Security Controls Auditing Utility using Nmap
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 5.0
# Date          : 05-Dec-2026
# Notes         : Original menu, scan-group and custom-selection structure retained.
#                 Pro adds a scoped control-validation suite; all commands use arrays.

set -Eeuo pipefail
IFS=$'\n\t'
umask 077

# ====== Dependency Handling ======
REQUIRED_CMDS=(nmap python3)
OPTIONAL_CMDS=(xsltproc whiptail arp-scan)
check_and_install_dependencies() {
    local missing=() cmd
    for cmd in "${REQUIRED_CMDS[@]}"; do
        command -v "$cmd" >/dev/null 2>&1 || missing+=("$cmd")
    done
    if ((${#missing[@]})); then
        printf '[!] Missing required command(s): %s\n' "${missing[*]}" >&2
        printf '    Install them using your organization-approved package manager.\n' >&2
        return 1
    fi
    for cmd in "${OPTIONAL_CMDS[@]}"; do command -v "$cmd" >/dev/null 2>&1 || true; done
}

# ====== Color Definitions ======
RED=$'\033[31m'; GREEN=$'\033[32m'; YELLOW=$'\033[33m'; BLUE=$'\033[34m'
CYAN=$'\033[36m'; RESET=$'\033[0m'
info() { printf '%b[+]%b %s\n' "$CYAN" "$RESET" "$*"; }
ok()   { printf '%b[✓]%b %s\n' "$GREEN" "$RESET" "$*"; }
warn() { printf '%b[!]%b %s\n' "$YELLOW" "$RESET" "$*" >&2; }
die()  { printf '%b[ERROR]%b %s\n' "$RED" "$RESET" "$*" >&2; exit 1; }
on_error() {
    local rc=$1 line=${2:-unknown}
    printf '[%s] Unexpected error (exit=%s) near line %s. Review %s.\n' \
        "$(date '+%F %T')" "$rc" "$line" "${RUN_LOG:-the terminal output}" >> "${RUN_LOG:-/dev/null}" 2>/dev/null || true
}
trap 'on_error "$?" "$LINENO"' ERR

# ====== Scope Validation ======
# Pro accepts a scope file or comma-separated targets. Only approved private /
# test address space is accepted, and domain answers are pinned before scans.
validate_scope() {
    local input_file="$1" targets_file="$2" mapping_file="$3" max_hosts="$4"
    python3 - "$input_file" "$targets_file" "$mapping_file" "$max_hosts" <<'PY'
import ipaddress, re, socket, sys
from pathlib import Path
src, out_targets, out_map, max_text = sys.argv[1:]
try:
    max_hosts=int(max_text)
    if max_hosts < 1: raise ValueError
except ValueError:
    print('Invalid maximum host count.',file=sys.stderr); sys.exit(2)
allowed=[ipaddress.ip_network(x) for x in (
 '10.0.0.0/8','172.16.0.0/12','192.168.0.0/16','127.0.0.0/8',
 '169.254.0.0/16','198.18.0.0/15','fc00::/7','fe80::/10','::1/128')]
def permitted(a): return any(a.version==n.version and a in n for n in allowed)
def hostname_ok(name):
 name=name.rstrip('.')
 if not name or len(name)>253: return False
 try: name=name.encode('idna').decode('ascii')
 except UnicodeError: return False
 return all(1<=len(p)<=63 and re.fullmatch(r'[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?',p) for p in name.split('.'))
def resolve(name):
 ans=set()
 try:
  for item in socket.getaddrinfo(name,None,type=socket.SOCK_STREAM): ans.add(ipaddress.ip_address(item[4][0].split('%',1)[0]))
 except socket.gaierror as e: raise ValueError(f'{name}: DNS resolution failed: {e}')
 if not ans: raise ValueError(f'{name}: DNS returned no addresses')
 outside=sorted(str(a) for a in ans if not permitted(a))
 if outside: raise ValueError(f'{name}: rejected; DNS returned out-of-scope address(es): {", ".join(outside)}')
 return sorted(ans,key=lambda a:(a.version,int(a)))
try: lines=Path(src).read_text(encoding='utf-8').splitlines()
except Exception as e: print(f'Cannot read scope file: {e}',file=sys.stderr); sys.exit(2)
normalized=[]; mapping=[]; errors=[]; families=set()
for no,raw in enumerate(lines,1):
 token=raw.split('#',1)[0].strip()
 if not token: continue
 if token.startswith('-') or any(c.isspace() for c in token) or '://' in token or any(c in token for c in (';','|','&','`','$','>','<','\\','"',"'")):
  errors.append(f'line {no}: unsupported target syntax: {token!r}'); continue
 try:
  try:
   net=ipaddress.ip_network(token,strict=False)
   if net.num_addresses>max_hosts: raise ValueError(f'{token}: exceeds host limit ({max_hosts})')
   if not permitted(net.network_address) or not permitted(net.broadcast_address): raise ValueError(f'{token}: CIDR is outside approved private/test ranges')
   addrs=list(net.hosts())
   if not addrs or net.num_addresses==1: addrs=[net.network_address]
   if any(not permitted(a) for a in addrs): raise ValueError(f'{token}: includes out-of-scope address')
  except ValueError as ip_err:
   if re.fullmatch(r'[0-9./:]+',token): raise ip_err
   if not hostname_ok(token): raise ValueError(f'{token}: invalid IP/CIDR or hostname')
   addrs=resolve(token)
  families.update(a.version for a in addrs)
  mapping.append((token,[str(a) for a in addrs])); normalized.extend(str(a) for a in addrs)
 except Exception as e: errors.append(f'line {no}: {e}')
unique=list(dict.fromkeys(normalized))
if errors: print('\n'.join(errors),file=sys.stderr); sys.exit(2)
if len(families)>1: print('Mixed IPv4/IPv6 scopes are not accepted in one run; split into separate assessments.',file=sys.stderr); sys.exit(2)
if not unique: print('No usable targets in approved scope.',file=sys.stderr); sys.exit(2)
if len(unique)>max_hosts: print(f'Normalized scope has {len(unique)} hosts; maximum is {max_hosts}.',file=sys.stderr); sys.exit(2)
Path(out_targets).write_text(''.join(x+'\n' for x in unique),encoding='utf-8')
with open(out_map,'w',encoding='utf-8') as f:
 for original,addrs in mapping: f.write(original+'\t'+','.join(addrs)+'\n')
print(f'Validated {len(unique)} unique in-scope address(es) from {len(mapping)} scope entry/entries.')
PY
}

# ====== Output Directories ======
init_output() {
    local label="$1"
    OUTPUT_DIR="${HOME}/Output"
    FILENAME="${label}_NATScanPro_$(date '+%Y%m%d_%H%M%S')"
    RUN_DIR="$OUTPUT_DIR/$FILENAME"
    mkdir -p -- "$OUTPUT_DIR" || die "Cannot create output directory: $OUTPUT_DIR"
    mkdir -m 700 -- "$RUN_DIR" || die "Cannot create run directory: $RUN_DIR"
    XML_OUTPUT_DIR="$RUN_DIR/Xml"; HTML_OUTPUT_DIR="$RUN_DIR/Web_View"
    mkdir -p -- "$XML_OUTPUT_DIR" "$HTML_OUTPUT_DIR"
    OUTPUT_FILE="$RUN_DIR/${FILENAME}.md"
    COMMAND_LOG="$RUN_DIR/command_log.txt"; RUN_LOG="$RUN_DIR/run.log"
    CONTROL_MATRIX="$RUN_DIR/control_test_matrix.csv"
    : > "$COMMAND_LOG"; : > "$RUN_LOG"
    printf 'test_id,description,control_under_test,expected_control_response,start_utc,end_utc,nmap_exit_code,xml_report,siem_validation_status\n' > "$CONTROL_MATRIX"
    printf '# NATScanPro Security Controls Assessment\n\n- Started: %s\n- Scope input: %s\n- Validated hosts: %s\n\n' \
        "$(date -Is)" "$TARGET" "${#TARGETS[@]}" > "$OUTPUT_FILE"
    cp -- "$SCOPE_INPUT_FILE" "$RUN_DIR/scope_input.txt"
    cp -- "$TARGETS_FILE" "$RUN_DIR/targets.txt"
    cp -- "$SCOPE_MAP_FILE" "$RUN_DIR/scope_mapping.tsv"
    printf 'Started: %s\nHost: %s\nUser: %s\nNmap: %s\n' \
        "$(date -Is)" "$(hostname 2>/dev/null || echo unknown)" "${USER:-unknown}" "$(nmap --version | head -n1)" >> "$RUN_LOG"
    SCAN_FAILURES=0
}

# ====== Report Generation ======
create_scan_summary() {
    local xml_file="$1" base="$2"
    python3 - "$xml_file" "${base}.json" "${base}.csv" "${base}.md" <<'PY'
import csv,json,sys,xml.etree.ElementTree as ET
from pathlib import Path
xml_path,json_path,csv_path,md_path=sys.argv[1:]
root=ET.parse(xml_path).getroot(); hosts=[]
for h in root.findall('host'):
 st=h.find('status'); status=st.get('state','unknown') if st is not None else 'unknown'
 addrs=[x.get('addr','') for x in h.findall('address')]; names=[x.get('name','') for x in h.findall('hostnames/hostname')]
 osm=[x.get('name','') for x in h.findall('os/osmatch')]; ports=[]
 for p in h.findall('ports/port'):
  state=p.find('state'); svc=p.find('service')
  ports.append({'protocol':p.get('protocol',''),'port':int(p.get('portid','0')),'state':state.get('state','unknown') if state is not None else 'unknown',
    'service':svc.get('name','') if svc is not None else '', 'product':svc.get('product','') if svc is not None else '', 'version':svc.get('version','') if svc is not None else ''})
 hosts.append({'state':status,'addresses':addrs,'hostnames':names,'os_matches':osm,'ports':ports})
Path(json_path).write_text(json.dumps({'source_xml':Path(xml_path).name,'hosts':hosts},indent=2),encoding='utf-8')
with open(csv_path,'w',newline='',encoding='utf-8') as f:
 w=csv.writer(f); w.writerow(['addresses','hostnames','host_state','protocol','port','port_state','service','product','version','os_matches'])
 for h in hosts:
  base=[','.join(h['addresses']),','.join(h['hostnames']),h['state']]
  if h['ports']:
   for p in h['ports']: w.writerow(base+[p['protocol'],p['port'],p['state'],p['service'],p['product'],p['version'],'; '.join(h['os_matches'])])
  else: w.writerow(base+['','','','','','','; '.join(h['os_matches'])])
with open(md_path,'w',encoding='utf-8') as f:
 f.write(f'# Scan summary: {Path(xml_path).stem}\n\n'); f.write(f'- Hosts represented: {len(hosts)}\n- Hosts up: {sum(h["state"]=="up" for h in hosts)}\n\n')
 f.write('| Address | Hostname | State | Open ports | OS match |\n|---|---|---|---|---|\n')
 for h in hosts:
  opened=', '.join(f"{p['port']}/{p['protocol']} ({p['service'] or 'unknown'})" for p in h['ports'] if p['state']=='open') or '—'
  f.write(f"| {', '.join(h['addresses']) or '—'} | {', '.join(h['hostnames']) or '—'} | {h['state']} | {opened} | {', '.join(h['os_matches']) or '—'} |\n")
PY
}

# ====== Stealth/Evasion Functions ======
STEALTH_ALL=false
STEALTH_CHOICES=""
declare -a STEALTH_SELECTED=()
NMAP_TIMING="-T3"
UDP_APPROVED=false
VULN_APPROVED=false

stealth_enabled() {
    local wanted="$1" item
    [[ "$STEALTH_ALL" == true ]] && return 0
    for item in "${STEALTH_SELECTED[@]}"; do [[ "$item" == "$wanted" ]] && return 0; done
    return 1
}

random_delay() {
    if stealth_enabled 1; then
        local delay=$((RANDOM % 4 + 1))
        printf '%b[*] Inter-scan jitter: %s second(s).%b\n' "$YELLOW" "$delay" "$RESET"
        sleep "$delay"
    fi
}

set_timing_profile() {
    if stealth_enabled 6; then
        printf '\nSelect Nmap timing profile:\n1. Paranoid (-T0)\n2. Sneaky (-T1)\n3. Polite (-T2)\n4. Normal (-T3)\n'
        read -r -p 'Enter timing (1-4, default 3): ' TIMING_CHOICE
        case "$TIMING_CHOICE" in
            1) NMAP_TIMING='-T0' ;; 2) NMAP_TIMING='-T1' ;; 3) NMAP_TIMING='-T2' ;; 4|'') NMAP_TIMING='-T3' ;;
            *) warn 'Invalid timing choice; using -T2.'; NMAP_TIMING='-T2' ;;
        esac
    fi
}

build_stealth_nmap_opts() {
    # Technique options are run as separate, named tests below. This avoids
    # mixing incompatible raw-packet options into ordinary service/NSE scans.
    STEALTH_OPTS=()
    if stealth_enabled 1; then STEALTH_OPTS+=(--randomize-hosts); fi
}

# ====== Scan Definitions ======
# The scan registry retains the original group/description/custom-menu pattern.
# [cmd] is a safe symbolic ID mapped to a Bash argument array in build_scan_command.
declare -A scan0=([group]="Host Discovery" [desc]="ARP Ping Scan" [cmd]="ARP_PING")
declare -A scan1=([group]="Host Discovery" [desc]="UDP Ping Scan" [cmd]="UDP_PING")
declare -A scan2=([group]="Host Discovery" [desc]="ICMP Echo Ping Scan" [cmd]="ICMP_ECHO")
declare -A scan3=([group]="Host Discovery" [desc]="ICMP Timestamp Ping Scan" [cmd]="ICMP_TIMESTAMP")
declare -A scan4=([group]="Host Discovery" [desc]="TCP SYN Ping Scan" [cmd]="TCP_SYN_PING")
declare -A scan5=([group]="Host Discovery" [desc]="TCP ACK Ping Scan" [cmd]="TCP_ACK_PING")
declare -A scan6=([group]="Host Discovery" [desc]="Combined Discovery Probes" [cmd]="COMBINED_DISCOVERY")
declare -A scan7=([group]="Host Discovery" [desc]="No-Ping Reachability Check" [cmd]="NO_PING")
declare -A scan8=([group]="Port & Service Discovery" [desc]="TCP Connect Scan" [cmd]="TCP_CONNECT")
declare -A scan9=([group]="Port & Service Discovery" [desc]="TCP SYN Scan" [cmd]="TCP_SYN")
declare -A scan10=([group]="Port & Service Discovery" [desc]="TCP Service Version Discovery" [cmd]="TCP_VERSION")
declare -A scan11=([group]="Port & Service Discovery" [desc]="UDP Top 100 Ports" [cmd]="UDP_TOP")
declare -A scan12=([group]="Port & Service Discovery" [desc]="All TCP Ports" [cmd]="ALL_TCP")
declare -A scan13=([group]="Port & Service Discovery" [desc]="HTTP Banner Grab" [cmd]="HTTP_BANNER")
declare -A scan14=([group]="Port & Service Discovery" [desc]="Safe NSE Enumeration" [cmd]="SAFE_NSE")
declare -A scan41=([group]="Port & Service Discovery" [desc]="SCTP INIT Top 100" [cmd]="SCTP_INIT")
declare -A scan42=([group]="Advanced" [desc]="IP Protocol Enumeration" [cmd]="IP_PROTOCOL")
declare -A scan15=([group]="Advanced" [desc]="FIN Flag Probe" [cmd]="TCP_FIN")
declare -A scan16=([group]="Advanced" [desc]="NULL Flag Probe" [cmd]="TCP_NULL")
declare -A scan17=([group]="Advanced" [desc]="Xmas Flag Probe" [cmd]="TCP_XMAS")
declare -A scan18=([group]="Advanced" [desc]="ACK Firewall Mapping" [cmd]="TCP_ACK")
declare -A scan19=([group]="Advanced" [desc]="TCP Window Firewall Mapping" [cmd]="TCP_WINDOW")
declare -A scan20=([group]="Advanced" [desc]="Maimon Flag Probe" [cmd]="TCP_MAIMON")
declare -A scan21=([group]="Advanced" [desc]="Fragmented SYN Probe" [cmd]="FRAGMENT_SYN")
declare -A scan22=([group]="Advanced" [desc]="MTU-Varied SYN Probe" [cmd]="MTU_SYN")
declare -A scan23=([group]="Advanced" [desc]="Source-Port 53 Policy Test" [cmd]="SOURCE_53")
declare -A scan24=([group]="Advanced" [desc]="Source-Port 80 Policy Test" [cmd]="SOURCE_80")
declare -A scan25=([group]="Advanced" [desc]="Source-Port 443 Policy Test" [cmd]="SOURCE_443")
declare -A scan26=([group]="Advanced" [desc]="Padded SYN Probe 32 Bytes" [cmd]="DATA_32")
declare -A scan27=([group]="Advanced" [desc]="Bad Checksum Control Test" [cmd]="BAD_CHECKSUM")
declare -A scan28=([group]="Advanced" [desc]="Randomized Host Order Probe" [cmd]="RANDOM_ORDER")
declare -A scan29=([group]="Advanced" [desc]="Low-and-Slow Probe" [cmd]="SLOW_RATE")
declare -A scan30=([group]="Advanced" [desc]="TTL 32 Header Test" [cmd]="TTL_32")
declare -A scan31=([group]="Advanced" [desc]="TTL 64 Header Test" [cmd]="TTL_64")
declare -A scan32=([group]="Advanced" [desc]="TTL 128 Header Test" [cmd]="TTL_128")
declare -A scan33=([group]="Advanced" [desc]="Payload Length 16 Bytes" [cmd]="DATA_16")
declare -A scan34=([group]="Advanced" [desc]="Payload Length 64 Bytes" [cmd]="DATA_64")
declare -A scan35=([group]="Vulnerability" [desc]="Vulnerability NSE Checks" [cmd]="VULN_NSE")
declare -A scan36=([group]="Vulnerability" [desc]="HTTP Enumeration" [cmd]="HTTP_ENUM")
declare -A scan37=([group]="Vulnerability" [desc]="SSL TLS Cipher Enumeration" [cmd]="SSL_CIPHERS")
declare -A scan38=([group]="OS Scanning" [desc]="OS Detection" [cmd]="OS_DETECTION")
declare -A scan39=([group]="OS Scanning" [desc]="SMB OS Discovery" [cmd]="SMB_OS")
declare -A scan40=([group]="OS Scanning" [desc]="HTTP Methods Enumeration" [cmd]="HTTP_METHODS")

SCANS=(scan0 scan1 scan2 scan3 scan4 scan5 scan6 scan7 scan8 scan9 scan10 scan11 scan12 scan13 scan14
       scan15 scan16 scan17 scan18 scan19 scan20 scan21 scan22 scan23 scan24 scan25 scan26 scan27 scan28
       scan29 scan30 scan31 scan32 scan33 scan34 scan35 scan36 scan37 scan38 scan39 scan40 scan41 scan42)

# Convert symbolic registry IDs into safe argument arrays; never eval a command string.
build_scan_command() {
    local scan_id="$1"
    SCAN_ARGS=(); SCAN_REQUIRES_ROOT=false; SCAN_HAS_UDP=false
    case "$scan_id" in
        ARP_PING) SCAN_ARGS=(-sn -PR); SCAN_REQUIRES_ROOT=true ;;
        UDP_PING) SCAN_ARGS=(-sn -PU53,67,123,161); SCAN_REQUIRES_ROOT=true ;;
        ICMP_ECHO) SCAN_ARGS=(-sn -PE); SCAN_REQUIRES_ROOT=true ;;
        ICMP_TIMESTAMP) SCAN_ARGS=(-sn -PP); SCAN_REQUIRES_ROOT=true ;;
        TCP_SYN_PING) SCAN_ARGS=(-sn -PS22,80,443,445,3389); SCAN_REQUIRES_ROOT=true ;;
        TCP_ACK_PING) SCAN_ARGS=(-sn -PA80,443); SCAN_REQUIRES_ROOT=true ;;
        COMBINED_DISCOVERY) SCAN_ARGS=(-sn -PE -PS22,80,443,445,3389 -PA80,443 -PU53,123); SCAN_REQUIRES_ROOT=true ;;
        NO_PING) SCAN_ARGS=(-Pn -p 22,80,443) ;;
        TCP_CONNECT) SCAN_ARGS=(-sT --top-ports 1000) ;;
        TCP_SYN) SCAN_ARGS=(-sS --top-ports 1000); SCAN_REQUIRES_ROOT=true ;;
        TCP_VERSION) SCAN_ARGS=(-sT -sV --version-light --top-ports 1000) ;;
        UDP_TOP) SCAN_ARGS=(-sU -sV --version-light --top-ports 100); SCAN_REQUIRES_ROOT=true; SCAN_HAS_UDP=true ;;
        ALL_TCP) SCAN_ARGS=(-sS -p-); SCAN_REQUIRES_ROOT=true ;;
        HTTP_BANNER) SCAN_ARGS=(-sT -sV --script=banner -p 80,443,8080,8443) ;;
        SAFE_NSE) SCAN_ARGS=(-sT -sV --script=default,safe --top-ports 1000) ;;
        SCTP_INIT) SCAN_ARGS=(-sY --top-ports 100); SCAN_REQUIRES_ROOT=true ;;
        IP_PROTOCOL) SCAN_ARGS=(-sO); SCAN_REQUIRES_ROOT=true ;;
        TCP_FIN) SCAN_ARGS=(-Pn -sF -p 1-1024); SCAN_REQUIRES_ROOT=true ;;
        TCP_NULL) SCAN_ARGS=(-Pn -sN -p 1-1024); SCAN_REQUIRES_ROOT=true ;;
        TCP_XMAS) SCAN_ARGS=(-Pn -sX -p 1-1024); SCAN_REQUIRES_ROOT=true ;;
        TCP_ACK) SCAN_ARGS=(-Pn -sA -p 1-1024); SCAN_REQUIRES_ROOT=true ;;
        TCP_WINDOW) SCAN_ARGS=(-Pn -sW -p 1-1024); SCAN_REQUIRES_ROOT=true ;;
        TCP_MAIMON) SCAN_ARGS=(-Pn -sM -p 1-1024); SCAN_REQUIRES_ROOT=true ;;
        FRAGMENT_SYN) SCAN_ARGS=(-Pn -sS -p 22,80,443 -f); SCAN_REQUIRES_ROOT=true ;;
        MTU_SYN) SCAN_ARGS=(-Pn -sS -p 22,80,443 --mtu 24); SCAN_REQUIRES_ROOT=true ;;
        SOURCE_53) SCAN_ARGS=(-Pn -sS -g 53 -p 22,80,443); SCAN_REQUIRES_ROOT=true ;;
        SOURCE_80) SCAN_ARGS=(-Pn -sS -g 80 -p 22,80,443); SCAN_REQUIRES_ROOT=true ;;
        SOURCE_443) SCAN_ARGS=(-Pn -sS -g 443 -p 22,80,443); SCAN_REQUIRES_ROOT=true ;;
        DATA_16) SCAN_ARGS=(-Pn -sS -p 22,80,443 --data-length 16); SCAN_REQUIRES_ROOT=true ;;
        DATA_32) SCAN_ARGS=(-Pn -sS -p 22,80,443 --data-length 32); SCAN_REQUIRES_ROOT=true ;;
        DATA_64) SCAN_ARGS=(-Pn -sS -p 22,80,443 --data-length 64); SCAN_REQUIRES_ROOT=true ;;
        BAD_CHECKSUM) SCAN_ARGS=(-Pn -sS -p 22,80,443 --badsum); SCAN_REQUIRES_ROOT=true ;;
        RANDOM_ORDER) SCAN_ARGS=(-sS -p 22,80,443 --randomize-hosts); SCAN_REQUIRES_ROOT=true ;;
        SLOW_RATE) SCAN_ARGS=(-Pn -sS -p 22,80,443 -T1 --scan-delay 2s); SCAN_REQUIRES_ROOT=true ;;
        TTL_32) SCAN_ARGS=(-Pn -sS -p 22,80,443 --ttl 32); SCAN_REQUIRES_ROOT=true ;;
        TTL_64) SCAN_ARGS=(-Pn -sS -p 22,80,443 --ttl 64); SCAN_REQUIRES_ROOT=true ;;
        TTL_128) SCAN_ARGS=(-Pn -sS -p 22,80,443 --ttl 128); SCAN_REQUIRES_ROOT=true ;;
        VULN_NSE) SCAN_ARGS=(-sT -sV --script=vuln --top-ports 1000) ;;
        HTTP_ENUM) SCAN_ARGS=(-sT --script=http-enum -p 80,443,8080,8443) ;;
        SSL_CIPHERS) SCAN_ARGS=(-sT --script=ssl-enum-ciphers -p 443,8443) ;;
        OS_DETECTION) SCAN_ARGS=(-O); SCAN_REQUIRES_ROOT=true ;;
        SMB_OS) SCAN_ARGS=(-sT --script=smb-os-discovery,smb-protocols -p 139,445) ;;
        HTTP_METHODS) SCAN_ARGS=(-sT --script=http-methods -p 80,443,8080,8443) ;;
        *) die "Unknown scan definition: $scan_id" ;;
    esac
}

# CSV-escape one field for the control matrix.
csv_quote() {
    local value="$1"
    value=${value//\"/\"\"}
    printf '"%s"' "$value"
}

# ====== Control-Test Interpretation ======
get_control_expectation() {
    local scan_id="$1"
    case "$scan_id" in
        FRAGMENT_SYN|MTU_SYN)
            CONTROL_NAME='IP fragment reassembly and packet normalization'
            EXPECTED_RESPONSE='Normalize or safely drop fragments; alert on prohibited or anomalous fragmentation.' ;;
        SOURCE_53|SOURCE_80|SOURCE_443)
            CONTROL_NAME='Source-port ACL and stateful firewall validation'
            EXPECTED_RESPONSE='Do not trust source port alone; enforce connection state and approved service policy.' ;;
        TCP_FIN|TCP_NULL|TCP_XMAS|TCP_ACK|TCP_WINDOW|TCP_MAIMON)
            CONTROL_NAME='TCP state tracking and flag-anomaly inspection'
            EXPECTED_RESPONSE='Apply stateful policy; log or alert on unexpected flag combinations and out-of-state probes.' ;;
        DATA_16|DATA_32|DATA_64|BAD_CHECKSUM)
            CONTROL_NAME='Packet payload and checksum validation'
            EXPECTED_RESPONSE='Normalize or reject malformed traffic; checksum-invalid packets should not be accepted as endpoint traffic.' ;;
        TTL_32|TTL_64|TTL_128)
            CONTROL_NAME='IP header consistency and TTL policy'
            EXPECTED_RESPONSE='Apply routing and inspection policy consistently; correlate unusual TTL patterns where configured.' ;;
        RANDOM_ORDER|SLOW_RATE)
            CONTROL_NAME='Behavioral scan analytics and low-rate detection'
            EXPECTED_RESPONSE='Correlate distributed/slow port-touch patterns over an appropriate detection window.' ;;
        IP_PROTOCOL|SCTP_INIT)
            CONTROL_NAME='Protocol allowlisting and network-layer inspection'
            EXPECTED_RESPONSE='Permit only approved protocols; log or block protocols not authorized for the segment.' ;;
        ARP_PING|UDP_PING|ICMP_ECHO|ICMP_TIMESTAMP|TCP_SYN_PING|TCP_ACK_PING|COMBINED_DISCOVERY|NO_PING)
            CONTROL_NAME='Host discovery and network segmentation policy'
            EXPECTED_RESPONSE='Expose only approved reachable assets; discovery traffic should be visible according to policy.' ;;
        *)
            CONTROL_NAME='Service exposure and application-layer inspection'
            EXPECTED_RESPONSE='Record permitted services and apply the expected application inspection policy.' ;;
    esac
}

# ====== Scan Execution Function ======
run_scan() {
    local description="$1" group="$2" scan_id="$3"
    build_scan_command "$scan_id"
    get_control_expectation "$scan_id"
    if [[ "$TARGET_FAMILY" == 6 && ( "$scan_id" == ARP_PING || "$scan_id" == ICMP_TIMESTAMP ) ]]; then
        warn "Skipping '$description': this IPv4-oriented probe is not applicable to the selected IPv6 scope."
        return 0
    fi
    if [[ "$SCAN_REQUIRES_ROOT" == true && "$EUID" -ne 0 ]]; then
        warn "Skipping '$description': raw-packet privileges are required; rerun in the approved privileged audit context."
        printf '\n## %s\n\nSKIPPED: raw-packet privileges required.\n' "$description" >> "$OUTPUT_FILE"
        return 0
    fi
    if [[ ( "$scan_id" == VULN_NSE || "$scan_id" == HTTP_ENUM ) && "$VULN_APPROVED" != true ]]; then
        warn 'NSE vulnerability / web enumeration scripts are not universally non-intrusive; review the selected scripts and approved change window.'
        read -r -p 'Authorize these checks for the approved test scope? (y/n): ' vuln_ok
        if [[ ! "$vuln_ok" =~ ^[Yy]$ ]]; then
            printf 'Skipped: operator did not authorize script-enumeration checks.\n' >> "$OUTPUT_FILE"
            return 0
        fi
        VULN_APPROVED=true
    fi
    if [[ "$SCAN_HAS_UDP" == true && "$UDP_APPROVED" != true ]]; then
        read -r -p 'UDP scanning can be slower and noisier. Run UDP top-100 check? (y/n): ' udp_ok
        if [[ ! "$udp_ok" =~ ^[Yy]$ ]]; then
            printf 'Skipped by operator.\n' >> "$OUTPUT_FILE"; return 0
        fi
        UDP_APPROVED=true
    fi
    random_delay
    local safe_desc prefix start_ts end_ts status=0 arg
    safe_desc="$(printf '%s' "$description" | tr -cs 'A-Za-z0-9._-' '_')"
    prefix="$XML_OUTPUT_DIR/${safe_desc}"
    local -a cmd=(nmap -n --reason --stats-every 30s --max-retries 2)
    if [[ "$TARGET_FAMILY" == 6 ]]; then cmd+=(-6); fi
    cmd+=("${SCAN_ARGS[@]}")
    if ((${#STEALTH_OPTS[@]})) && [[ "$scan_id" != RANDOM_ORDER ]]; then cmd+=("${STEALTH_OPTS[@]}"); fi
    if [[ "$scan_id" != SLOW_RATE ]]; then cmd+=("$NMAP_TIMING"); fi
    # Randomized-host ordering is an independent test, not silently applied to all scans.
    cmd+=(-oA "$prefix" "${TARGETS[@]}")
    start_ts="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    {
        printf '\n[%s] [%s] %s\nCOMMAND:' "$(date -Is)" "$scan_id" "$description"
        printf ' %q' "${cmd[@]}"; printf '\n'
    } >> "$COMMAND_LOG"
    printf '\n## %s\n\n' "$description" >> "$OUTPUT_FILE"
    info "Running $description against ${#TARGETS[@]} validated target(s)."
    if "${cmd[@]}" 2>&1 | tee -a "$OUTPUT_FILE" "$RUN_LOG"; then
        ok "$description completed."
    else
        status=$?; SCAN_FAILURES=$((SCAN_FAILURES + 1))
        warn "$description failed (exit $status); continuing with remaining checks."
        printf 'Scan failed with exit code %s.\n' "$status" >> "$OUTPUT_FILE"
    fi
    end_ts="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
    {
        csv_quote "$scan_id"; printf ','
        csv_quote "$description"; printf ','
        csv_quote "$CONTROL_NAME"; printf ','
        csv_quote "$EXPECTED_RESPONSE"; printf ','
        csv_quote "$start_ts"; printf ','
        csv_quote "$end_ts"; printf ','
        csv_quote "$status"; printf ','
        csv_quote "${safe_desc}.xml"; printf ','
        csv_quote 'PENDING - correlate with IDS/IPS/NDR/SIEM'; printf '\n'
    } >> "$CONTROL_MATRIX"
    if [[ -s "${prefix}.xml" ]]; then
        if command -v xsltproc >/dev/null 2>&1; then
            xsltproc "${prefix}.xml" -o "${HTML_OUTPUT_DIR}/${safe_desc}.html" >> "$RUN_LOG" 2>&1 || warn "HTML conversion failed for $description."
        fi
        if create_scan_summary "${prefix}.xml" "$prefix"; then
            printf '\nReports: [XML](./Xml/%s.xml), [JSON](./Xml/%s.json), [CSV](./Xml/%s.csv), [Summary](./Xml/%s.md)\n' \
                "$safe_desc" "$safe_desc" "$safe_desc" "$safe_desc" >> "$OUTPUT_FILE"
            [[ ! -s "${HTML_OUTPUT_DIR}/${safe_desc}.html" ]] || printf '[HTML](./Web_View/%s.html)\n' "$safe_desc" >> "$OUTPUT_FILE"
        else
            warn "XML report parsing failed for $description."; SCAN_FAILURES=$((SCAN_FAILURES + 1))
        fi
    else
        warn "Nmap did not produce XML output for $description."; SCAN_FAILURES=$((SCAN_FAILURES + 1))
    fi
}

# ====== Functions for each scan group ======
host_discovery_scans() {
    printf '%b[+] Host Discovery %b ⬎\n\n' "$YELLOW" "$RESET"
    for name in scan0 scan1 scan2 scan3 scan4 scan5 scan6 scan7; do
        declare -n scan="$name"; printf '%bRunning scan: %s%b\n' "$CYAN" "${scan[desc]}" "$RESET"
        run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}"
    done
}

port_service_discovery_scans() {
    printf '%b[+] Port & Service Discovery %b ⬎\n\n' "$YELLOW" "$RESET"
    for name in scan8 scan9 scan10 scan11 scan12 scan13 scan14 scan41; do
        declare -n scan="$name"; printf '%bRunning scan: %s%b\n' "$CYAN" "${scan[desc]}" "$RESET"
        run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}"
    done
}

advanced_scanning_techniques() {
    printf '%b[+] Advanced Scanning Techniques & Security Control Validation %b ⬎\n\n' "$YELLOW" "$RESET"
    info 'Running baseline service/vulnerability enumeration and firewall mapping before selected packet-variation tests.'
    run_scan 'Vulnerability NSE Checks' 'Vulnerability' VULN_NSE
    run_scan 'HTTP Enumeration' 'Vulnerability' HTTP_ENUM
    run_scan 'SSL TLS Cipher Enumeration' 'Vulnerability' SSL_CIPHERS
    run_scan 'IP Protocol Enumeration' 'Advanced' IP_PROTOCOL
    run_scan 'ACK Firewall Mapping Baseline' 'Advanced' TCP_ACK

    if stealth_enabled 1; then
        run_scan 'Randomized Host Order Probe' 'Advanced' RANDOM_ORDER
        run_scan 'Low-and-Slow Probe' 'Advanced' SLOW_RATE
    fi
    if stealth_enabled 2; then
        run_scan 'Fragmented SYN Probe' 'Advanced' FRAGMENT_SYN
        run_scan 'MTU-Varied SYN Probe' 'Advanced' MTU_SYN
    fi
    if stealth_enabled 3; then
        run_scan 'Source-Port 53 Policy Test' 'Advanced' SOURCE_53
        run_scan 'Source-Port 80 Policy Test' 'Advanced' SOURCE_80
        run_scan 'Source-Port 443 Policy Test' 'Advanced' SOURCE_443
    fi
    if stealth_enabled 4; then
        run_scan 'FIN Flag Probe' 'Advanced' TCP_FIN
        run_scan 'NULL Flag Probe' 'Advanced' TCP_NULL
        run_scan 'Xmas Flag Probe' 'Advanced' TCP_XMAS
        run_scan 'ACK Firewall Mapping' 'Advanced' TCP_ACK
        run_scan 'TCP Window Firewall Mapping' 'Advanced' TCP_WINDOW
        run_scan 'Maimon Flag Probe' 'Advanced' TCP_MAIMON
    fi
    if stealth_enabled 5; then
        run_scan 'Payload Length 16 Bytes' 'Advanced' DATA_16
        run_scan 'Padded SYN Probe 32 Bytes' 'Advanced' DATA_32
        run_scan 'Payload Length 64 Bytes' 'Advanced' DATA_64
        run_scan 'Bad Checksum Control Test' 'Advanced' BAD_CHECKSUM
        run_scan 'TTL 32 Header Test' 'Advanced' TTL_32
        run_scan 'TTL 64 Header Test' 'Advanced' TTL_64
        run_scan 'TTL 128 Header Test' 'Advanced' TTL_128
    fi
    printf '\nControl-validation telemetry correlation is required: compare each test timestamp and scan ID in control_test_matrix.csv with firewall, IDS/IPS, NDR, and SIEM events. Nmap output alone cannot prove that a security control generated an alert.\n' >> "$OUTPUT_FILE"
}

os_scanning() {
    printf '%b[+] OS Scanning %b ⬎\n\n' "$YELLOW" "$RESET"
    run_scan 'OS Detection' 'OS Scanning' OS_DETECTION
    run_scan 'SMB OS Discovery' 'OS Scanning' SMB_OS
    run_scan 'HTTP Methods Enumeration' 'OS Scanning' HTTP_METHODS
}

# ====== Custom Scan Selection ======
custom_scan_selection() {
    local selected='' idx name
    if command -v whiptail >/dev/null 2>&1; then
        local -a checklist=()
        for idx in "${!SCANS[@]}"; do
            name="${SCANS[$idx]}"; declare -n scan="$name"
            checklist+=("$idx" "${scan[group]} - ${scan[desc]}" OFF)
        done
        selected="$(whiptail --separate-output --checklist 'Select scans to run:' 30 110 22 "${checklist[@]}" 3>&1 1>&2 2>&3)" || return 0
    else
        printf '\nAvailable individual scans:\n'
        for idx in "${!SCANS[@]}"; do name="${SCANS[$idx]}"; declare -n scan="$name"; printf '%2s. %-25s %s\n' "$idx" "${scan[group]}" "${scan[desc]}"; done
        read -r -p 'Enter scan numbers separated by spaces (blank to cancel): ' selected
    fi
    [[ -n "$selected" ]] || { info 'No individual scans selected.'; return 0; }
    local -a selected_array
    selected="${selected//$'\n'/ }"
    local IFS=$' \t'
    read -r -a selected_array <<< "$selected"
    for idx in "${selected_array[@]}"; do
        [[ "$idx" =~ ^[0-9]+$ ]] || { warn "Invalid scan number: $idx"; continue; }
        (( idx < ${#SCANS[@]} )) || { warn "Scan number out of range: $idx"; continue; }
        name="${SCANS[$idx]}"; declare -n scan="$name"
        printf '%bRunning custom scan: %s%b\n' "$CYAN" "${scan[desc]}" "$RESET"
        run_scan "${scan[desc]}" "${scan[group]}" "${scan[cmd]}"
    done
}

# ====== User Input ======
check_and_install_dependencies || exit 1
printf '\n%b[+] Required Information ⬎%b\n\n' "$YELLOW" "$RESET"
read -r -p 'Enter Target IP / Domain, comma-separated targets, or scope-file path: ' TARGET
[[ -n "$TARGET" ]] || die 'No target or scope file provided.'
MAX_HOSTS=512
SCOPE_INPUT_FILE="$(mktemp)"; TARGETS_FILE="$(mktemp)"; SCOPE_MAP_FILE="$(mktemp)"
trap 'rm -f -- "${SCOPE_INPUT_FILE:-}" "${TARGETS_FILE:-}" "${SCOPE_MAP_FILE:-}"' EXIT
if [[ -f "$TARGET" ]]; then
    cp -- "$TARGET" "$SCOPE_INPUT_FILE" || die "Cannot read scope file: $TARGET"
else
    IFS=',' read -r -a target_entries <<< "$TARGET"
    for entry in "${target_entries[@]}"; do printf '%s\n' "${entry//[[:space:]]/}" >> "$SCOPE_INPUT_FILE"; done
fi
validate_scope "$SCOPE_INPUT_FILE" "$TARGETS_FILE" "$SCOPE_MAP_FILE" "$MAX_HOSTS" || die 'Scope validation failed; no scans were started.'
mapfile -t TARGETS < "$TARGETS_FILE"
((${#TARGETS[@]} > 0)) || die 'No validated targets found.'
TARGET_FAMILY="$(python3 -c 'import ipaddress,sys; print(ipaddress.ip_address(sys.argv[1]).version)' "${TARGETS[0]}")"
TARGET_LABEL="$(printf '%s' "${TARGET##*/}" | tr -cs 'A-Za-z0-9._-' '_' | cut -c1-48)"
init_output "$TARGET_LABEL"
info "Validated ${#TARGETS[@]} address(es) from approved scope."
info "Reports will be saved to: $RUN_DIR"

# ====== Stealth/Evasion Menu ======
printf '\n%b[+] Advanced Control-Validation Options ⬎%b\n\n' "$YELLOW" "$RESET"
printf 'Select controlled packet-variation tests to assess firewall / IDS / IPS handling:\n'
printf '1. Randomized pacing and host order\n'
printf '2. IP fragmentation and MTU variation\n'
printf '3. Source-port policy validation (53, 80, 443)\n'
printf '4. TCP flag probes (FIN, NULL, Xmas, ACK, Window, Maimon)\n'
printf '5. Payload, checksum, and TTL variation\n'
printf '6. Timing profile (T0-T3)\n'
printf '7. Enable ALL controlled validation tests\n'
printf '0. None (baseline checks only)\n\n'
read -r -p 'Enter choices (comma-separated, e.g. 1,2,4): ' STEALTH_CHOICES
IFS=', ' read -r -a requested_choices <<< "$STEALTH_CHOICES"
for choice in "${requested_choices[@]}"; do
    [[ -z "$choice" ]] && continue
    case "$choice" in
        1|2|3|4|5|6) STEALTH_SELECTED+=("$choice") ;;
        7) STEALTH_ALL=true; STEALTH_SELECTED=(1 2 3 4 5 6) ;;
        0) ;;
        *) warn "Ignoring invalid option: $choice" ;;
    esac
done
set_timing_profile
build_stealth_nmap_opts

# ====== Main Menu ======
while true; do
    printf '\n%bSelect Scan groups:%b\n' "$CYAN" "$RESET"
    printf '1. Host Discovery Scans\n2. Port & Service Discovery Scans\n3. Advanced Scanning Techniques / Control Validation\n4. OS Scanning\n5. Run All Scans\n6. Custom (select individual scans)\n0. Exit\n\n'
    read -r -p 'Enter your choices (space-separated, 0-6): ' choices
    [[ -n "$choices" ]] || continue
    [[ "$choices" == '0' ]] && { info 'Exiting.'; break; }
    IFS=' ,' read -r -a choice_array <<< "$choices"
    for choice in "${choice_array[@]}"; do
        case "$choice" in
            1) host_discovery_scans ;;
            2) port_service_discovery_scans ;;
            3) advanced_scanning_techniques ;;
            4) os_scanning ;;
            5) host_discovery_scans; port_service_discovery_scans; advanced_scanning_techniques; os_scanning ;;
            6) custom_scan_selection ;;
            *) warn "Invalid choice: $choice" ;;
        esac
    done
    printf '\n%bScan batch completed: %s%b\n' "$GREEN" "$(date '+%d-%m-%Y %H:%M:%S')" "$RESET"
    printf '%bFull output saved in: %s%b\n' "$GREEN" "$OUTPUT_FILE" "$RESET"
done
printf '\n- Completed: %s\n- Scan/report failures: %s\n- Control test matrix: control_test_matrix.csv\n' \
    "$(date -Is)" "$SCAN_FAILURES" >> "$OUTPUT_FILE"
if (( SCAN_FAILURES > 0 )); then warn "NATScanPro completed with $SCAN_FAILURES scan/report failure(s). Review $RUN_LOG."; exit 2; fi
ok "NATScanPro completed. Results: $RUN_DIR"
