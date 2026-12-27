#!/usr/bin/env bash
# Scanning/NATScan.sh
# Description   : Automated Network Infrastructure Auditing Utility using Nmap
# Developer     : Sorathiya Viral (Sileosec)
# Version       : 3.0
# Date          : 05-Dec-2026
# Notes         : Original menu/group structure retained; execution and reporting enhanced.

set -Eeuo pipefail
IFS=$'\n\t'
umask 077

# ====== Dependency Handling ======
REQUIRED_CMDS=(nmap python3)
OPTIONAL_CMDS=(xsltproc arp-scan)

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
    for cmd in "${OPTIONAL_CMDS[@]}"; do
        command -v "$cmd" >/dev/null 2>&1 || true
    done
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
# The default policy accepts private/test ranges only. DNS answers are pinned
# to numeric addresses before Nmap is started, preventing later DNS changes.
validate_scope() {
    local input_file="$1" targets_file="$2" mapping_file="$3" max_hosts="$4"
    python3 - "$input_file" "$targets_file" "$mapping_file" "$max_hosts" <<'PY'
import ipaddress, re, socket, sys
from pathlib import Path
src, out_targets, out_map, max_text = sys.argv[1:]
try:
    max_hosts = int(max_text)
    if max_hosts < 1: raise ValueError
except ValueError:
    print('Invalid maximum host count.', file=sys.stderr); sys.exit(2)
allowed = [ipaddress.ip_network(x) for x in (
    '10.0.0.0/8', '172.16.0.0/12', '192.168.0.0/16',
    '127.0.0.0/8', '169.254.0.0/16', '198.18.0.0/15',
    'fc00::/7', 'fe80::/10', '::1/128')]
def permitted(a): return any(a.version == n.version and a in n for n in allowed)
def hostname_ok(name):
    name = name.rstrip('.')
    if not name or len(name) > 253: return False
    try: name = name.encode('idna').decode('ascii')
    except UnicodeError: return False
    return all(1 <= len(p) <= 63 and re.fullmatch(r'[A-Za-z0-9](?:[A-Za-z0-9-]*[A-Za-z0-9])?', p) for p in name.split('.'))
def resolve(name):
    ans = set()
    try:
        for item in socket.getaddrinfo(name, None, type=socket.SOCK_STREAM):
            ans.add(ipaddress.ip_address(item[4][0].split('%', 1)[0]))
    except socket.gaierror as e: raise ValueError(f'{name}: DNS resolution failed: {e}')
    if not ans: raise ValueError(f'{name}: DNS returned no addresses')
    outside = sorted(str(x) for x in ans if not permitted(x))
    if outside: raise ValueError(f'{name}: rejected; DNS returned out-of-scope address(es): {", ".join(outside)}')
    return sorted(ans, key=lambda a: (a.version, int(a)))
try: lines = Path(src).read_text(encoding='utf-8').splitlines()
except Exception as e: print(f'Cannot read scope file: {e}', file=sys.stderr); sys.exit(2)
normalized, mapping, errors, families = [], [], [], set()
for no, raw in enumerate(lines, 1):
    token = raw.split('#', 1)[0].strip()
    if not token: continue
    if token.startswith('-') or any(c.isspace() for c in token) or '://' in token or any(c in token for c in (';', '|', '&', '`', '$', '>', '<', '\\', '"', "'")):
        errors.append(f'line {no}: unsupported target syntax: {token!r}'); continue
    try:
        try:
            net = ipaddress.ip_network(token, strict=False)
            if net.num_addresses > max_hosts: raise ValueError(f'{token}: exceeds host limit ({max_hosts})')
            if not permitted(net.network_address) or not permitted(net.broadcast_address):
                raise ValueError(f'{token}: CIDR is outside approved private/test ranges')
            addrs = list(net.hosts())
            if not addrs: addrs = [net.network_address]
            if net.num_addresses == 1: addrs = [net.network_address]
            if any(not permitted(a) for a in addrs): raise ValueError(f'{token}: includes out-of-scope address')
        except ValueError as ip_err:
            if re.fullmatch(r'[0-9./:]+', token): raise ip_err
            if not hostname_ok(token): raise ValueError(f'{token}: invalid IP/CIDR or hostname')
            addrs = resolve(token)
        families.update(a.version for a in addrs)
        mapping.append((token, [str(a) for a in addrs]))
        normalized.extend(str(a) for a in addrs)
    except Exception as e: errors.append(f'line {no}: {e}')
unique = list(dict.fromkeys(normalized))
if errors:
    print('\n'.join(errors), file=sys.stderr); sys.exit(2)
if len(families) > 1:
    print('Mixed IPv4/IPv6 scopes are not accepted in one run; split them into separate assessments.', file=sys.stderr); sys.exit(2)
if not unique: print('No usable targets in scope.', file=sys.stderr); sys.exit(2)
if len(unique) > max_hosts: print(f'Normalized scope has {len(unique)} hosts; maximum is {max_hosts}.', file=sys.stderr); sys.exit(2)
Path(out_targets).write_text(''.join(x + '\n' for x in unique), encoding='utf-8')
with open(out_map, 'w', encoding='utf-8') as f:
    for original, addrs in mapping: f.write(original + '\t' + ','.join(addrs) + '\n')
print(f'Validated {len(unique)} unique in-scope address(es) from {len(mapping)} scope entry/entries.')
PY
}

# ====== Output Directories ======
init_output() {
    local label="$1"
    OUTPUT_DIR="${HOME}/Output"
    FILENAME="${label}_NATScan_$(date '+%Y%m%d_%H%M%S')"
    RUN_DIR="$OUTPUT_DIR/$FILENAME"
    mkdir -p -- "$OUTPUT_DIR" || die "Cannot create output directory: $OUTPUT_DIR"
    mkdir -m 700 -- "$RUN_DIR" || die "Cannot create run directory: $RUN_DIR"
    XML_OUTPUT_DIR="$RUN_DIR/Xml"
    HTML_OUTPUT_DIR="$RUN_DIR/Web_View"
    mkdir -p -- "$XML_OUTPUT_DIR" "$HTML_OUTPUT_DIR"
    OUTPUT_FILE="$RUN_DIR/${FILENAME}.md"
    COMMAND_LOG="$RUN_DIR/command_log.txt"
    RUN_LOG="$RUN_DIR/run.log"
    : > "$COMMAND_LOG"; : > "$RUN_LOG"
    printf '# NATScan Assessment\n\n- Started: %s\n- Target input: %s\n- Validated hosts: %s\n\n' \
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
import csv, json, sys, xml.etree.ElementTree as ET
from pathlib import Path
xml_path, json_path, csv_path, md_path = sys.argv[1:]
root = ET.parse(xml_path).getroot(); hosts=[]
for h in root.findall('host'):
    st=h.find('status'); status=st.get('state','unknown') if st is not None else 'unknown'
    addrs=[x.get('addr','') for x in h.findall('address')]
    names=[x.get('name','') for x in h.findall('hostnames/hostname')]
    osmatches=[x.get('name','') for x in h.findall('os/osmatch')]
    ports=[]
    for p in h.findall('ports/port'):
        state=p.find('state'); svc=p.find('service')
        ports.append({'protocol':p.get('protocol',''), 'port':int(p.get('portid','0')),
          'state':state.get('state','unknown') if state is not None else 'unknown',
          'service':svc.get('name','') if svc is not None else '',
          'product':svc.get('product','') if svc is not None else '',
          'version':svc.get('version','') if svc is not None else ''})
    hosts.append({'state':status,'addresses':addrs,'hostnames':names,'os_matches':osmatches,'ports':ports})
Path(json_path).write_text(json.dumps({'source_xml':Path(xml_path).name,'hosts':hosts},indent=2),encoding='utf-8')
with open(csv_path,'w',newline='',encoding='utf-8') as f:
    w=csv.writer(f); w.writerow(['addresses','hostnames','host_state','protocol','port','port_state','service','product','version','os_matches'])
    for h in hosts:
        base=[','.join(h['addresses']),','.join(h['hostnames']),h['state']]
        if h['ports']:
            for p in h['ports']: w.writerow(base+[p['protocol'],p['port'],p['state'],p['service'],p['product'],p['version'],'; '.join(h['os_matches'])])
        else: w.writerow(base+['','','','','','','; '.join(h['os_matches'])])
with open(md_path,'w',encoding='utf-8') as f:
    f.write(f'# Scan summary: {Path(xml_path).stem}\n\n')
    f.write(f'- Hosts represented: {len(hosts)}\n- Hosts up: {sum(x["state"]=="up" for x in hosts)}\n\n')
    f.write('| Address | Hostname | State | Open ports | OS match |\n|---|---|---|---|---|\n')
    for h in hosts:
        opened=', '.join(f"{p['port']}/{p['protocol']} ({p['service'] or 'unknown'})" for p in h['ports'] if p['state']=='open') or '—'
        f.write(f"| {', '.join(h['addresses']) or '—'} | {', '.join(h['hostnames']) or '—'} | {h['state']} | {opened} | {', '.join(h['os_matches']) or '—'} |\n")
PY
}

# ====== Scan Execution Function ======
# Arguments are passed as a Bash array; no eval or shell-string execution is used.
run_scan() {
    local description="$1" group="$2"; shift 2
    local safe_desc prefix status=0 arg requires_root=false
    safe_desc="$(printf '%s' "$description" | tr -cs 'A-Za-z0-9._-' '_')"
    prefix="$XML_OUTPUT_DIR/${safe_desc}"
    local -a scan_args=("$@") cmd=(nmap -n --reason --stats-every 30s --max-retries 2)

    for arg in "${scan_args[@]}"; do
        case "$arg" in
            -PR|-PE|-PP|-PM|-PU*|-PO*|-sS|-sU|-sY|-sN|-sF|-sX|-sW|-sM|-O|-f|--mtu|--badsum|-g|--source-port)
                requires_root=true ;;
        esac
    done
    if [[ "$requires_root" == true && "$EUID" -ne 0 ]]; then
        warn "Skipping '$description': this raw-packet check requires the approved privileged execution context."
        printf '\n## %s\n\nSKIPPED: raw-packet privileges required.\n' "$description" >> "$OUTPUT_FILE"
        return 0
    fi

    if [[ "$TARGET_FAMILY" == 6 ]]; then cmd+=(-6); fi
    cmd+=("${scan_args[@]}" -oA "$prefix" "${TARGETS[@]}")
    {
        printf '\n[%s] %s\nCOMMAND:' "$(date -Is)" "$description"
        printf ' %q' "${cmd[@]}"
        printf '\n'
    } >> "$COMMAND_LOG"
    printf '\n## %s\n\n' "$description" >> "$OUTPUT_FILE"
    info "Running $description against ${#TARGETS[@]} validated target(s)."
    if "${cmd[@]}" 2>&1 | tee -a "$OUTPUT_FILE" "$RUN_LOG"; then
        ok "$description completed."
    else
        status=$?
        SCAN_FAILURES=$((SCAN_FAILURES + 1))
        warn "$description failed (exit $status); continuing with remaining checks."
        printf '\nScan failed with exit code %s. See run.log.\n' "$status" >> "$OUTPUT_FILE"
    fi
    if [[ -s "${prefix}.xml" ]]; then
        if command -v xsltproc >/dev/null 2>&1; then
            xsltproc "${prefix}.xml" -o "${HTML_OUTPUT_DIR}/${safe_desc}.html" >> "$RUN_LOG" 2>&1 || warn "HTML conversion failed for $description."
        fi
        if create_scan_summary "${prefix}.xml" "$prefix"; then
            printf '\nReports: [XML](./Xml/%s.xml), [JSON](./Xml/%s.json), [CSV](./Xml/%s.csv), [Summary](./Xml/%s.md)\n' \
                "$safe_desc" "$safe_desc" "$safe_desc" "$safe_desc" >> "$OUTPUT_FILE"
            [[ ! -s "${HTML_OUTPUT_DIR}/${safe_desc}.html" ]] || printf '[HTML](./Web_View/%s.html)\n' "$safe_desc" >> "$OUTPUT_FILE"
        else
            warn "Could not parse XML report for $description. Raw Nmap output retained."
            SCAN_FAILURES=$((SCAN_FAILURES + 1))
        fi
    else
        warn "Nmap did not produce XML output for $description."
        SCAN_FAILURES=$((SCAN_FAILURES + 1))
    fi
}

# ====== Functions for each scan group ======
host_discovery_scans() {
    printf '%b[+] Host Discovery %b ⬎\n\n' "$YELLOW" "$RESET"
    run_scan "ARP Ping Scan" "Host Discovery" -sn -PR
    run_scan "ICMP Echo Ping Scan" "Host Discovery" -sn -PE
    run_scan "ICMP Timestamp Ping Scan" "Host Discovery" -sn -PP
    run_scan "TCP SYN Ping Scan" "Host Discovery" -sn -PS22,80,443,445,3389
    run_scan "TCP ACK Ping Scan" "Host Discovery" -sn -PA80,443
    run_scan "UDP Ping Scan" "Host Discovery" -sn -PU53,123,161
    run_scan "Combined Discovery Probes" "Host Discovery" -sn -PE -PS22,80,443,445,3389 -PA80,443 -PU53,123
    run_scan "No-Ping Reachability Check" "Host Discovery" -Pn -p 22,80,443
}

port_service_discovery_scans() {
    printf '%b[+] Port & Service Discovery %b ⬎\n\n' "$YELLOW" "$RESET"
    run_scan "TCP Connect Top 1000" "Port Service" -sT --top-ports 1000
    run_scan "TCP SYN Top 1000" "Port Service" -sS --top-ports 1000
    run_scan "TCP Service Version Detection" "Port Service" -sT -sV --version-light --top-ports 1000
    run_scan "UDP Top 100" "Port Service" -sU --top-ports 100
    run_scan "TCP and Selected UDP Services" "Port Service" -sS -sU -p T:22,53,80,111,139,443,445,3389,8080,U:53,67,123,161,500
    run_scan "HTTP Banner Discovery" "Port Service" -sT -sV --script=banner -p 80,443,8080,8443
    run_scan "Safe NSE Service Enumeration" "Port Service" -sT -sV --script=safe --top-ports 1000
}

advanced_scanning_techniques() {
    printf '%b[+] Advanced Scanning Techniques %b ⬎\n\n' "$YELLOW" "$RESET"
    run_scan "TCP Service Version Intensity" "Advanced" -sT -sV --version-intensity 7 --top-ports 1000
    run_scan "Default NSE Enumeration" "Advanced" -sT -sC --top-ports 1000
    run_scan "HTTP Methods Enumeration" "Advanced" -sT --script=http-methods -p 80,443,8080,8443
    run_scan "SSL TLS Cipher Enumeration" "Advanced" -sT --script=ssl-enum-ciphers -p 443,8443
    run_scan "SMB Protocol Discovery" "Advanced" -sT --script=smb-os-discovery,smb-protocols -p 139,445
}

os_scanning() {
    printf '%b[+] OS Scanning %b ⬎\n\n' "$YELLOW" "$RESET"
    run_scan "OS Detection" "OS Detection" -O
    run_scan "SMB OS Discovery" "OS Detection" -sT --script=smb-os-discovery -p 139,445
}

# ====== Main Input ======
check_and_install_dependencies || exit 1
printf '\n%b[+] Required Information ⬎%b\n\n' "$YELLOW" "$RESET"
read -r -p 'Enter Target IP / Domain / CIDR: ' TARGET
[[ -n "$TARGET" ]] || die 'No target provided.'
MAX_HOSTS=256
SCOPE_INPUT_FILE="$(mktemp)"; TARGETS_FILE="$(mktemp)"; SCOPE_MAP_FILE="$(mktemp)"
trap 'rm -f -- "${SCOPE_INPUT_FILE:-}" "${TARGETS_FILE:-}" "${SCOPE_MAP_FILE:-}"' EXIT
printf '%s\n' "$TARGET" > "$SCOPE_INPUT_FILE"
validate_scope "$SCOPE_INPUT_FILE" "$TARGETS_FILE" "$SCOPE_MAP_FILE" "$MAX_HOSTS" || die 'Scope validation failed; no scan was started.'
mapfile -t TARGETS < "$TARGETS_FILE"
((${#TARGETS[@]} > 0)) || die 'No target addresses resolved.'
TARGET_FAMILY="$(python3 -c 'import ipaddress,sys; print(ipaddress.ip_address(sys.argv[1]).version)' "${TARGETS[0]}")"
TARGET_LABEL="$(printf '%s' "$TARGET" | tr -cs 'A-Za-z0-9._-' '_' | cut -c1-48)"
init_output "$TARGET_LABEL"
info "Validated ${#TARGETS[@]} target address(es)."
info "Full output will be saved to: $OUTPUT_FILE"

# ====== Main Menu ======
while true; do
    printf '\n%bSelect Scan groups:%b\n' "$CYAN" "$RESET"
    printf '1. Host Discovery Scans\n2. Port & Service Discovery Scans\n3. Advanced Scanning Techniques\n4. OS Scanning\n5. Run All Scans\n0. Exit\n\n'
    read -r -p 'Enter your choices (space-separated, 0-5): ' choices
    [[ -n "$choices" ]] || continue
    if [[ "$choices" == '0' ]]; then info 'Exiting.'; break; fi
    IFS=' ,' read -r -a choice_array <<< "$choices"
    for choice in "${choice_array[@]}"; do
        case "$choice" in
            1) host_discovery_scans ;;
            2) port_service_discovery_scans ;;
            3) advanced_scanning_techniques ;;
            4) os_scanning ;;
            5) host_discovery_scans; port_service_discovery_scans; advanced_scanning_techniques; os_scanning ;;
            *) warn "Invalid choice: $choice" ;;
        esac
    done
    printf '\n%bScan batch completed: %s%b\n' "$GREEN" "$(date '+%d-%m-%Y %H:%M:%S')" "$RESET"
    printf '%bFull output saved in: %s%b\n' "$GREEN" "$OUTPUT_FILE" "$RESET"
done
printf '\n- Completed: %s\n- Scan failures: %s\n' "$(date -Is)" "$SCAN_FAILURES" >> "$OUTPUT_FILE"
if (( SCAN_FAILURES > 0 )); then warn "NATScan completed with $SCAN_FAILURES scan/report failure(s). Review $RUN_LOG."; exit 2; fi
ok "NATScan completed. Results: $RUN_DIR"
