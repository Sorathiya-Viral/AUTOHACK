```json
{
  "REGISTRY_METADATA": {
    "version": "1.0.0",
    "target_architecture": "Automated Multi-Source Correlation Engine",
    "updated_at": "2026-08-22",
    "total_sub_buckets": 10
  },

  "SUB_BUCKET_01_EMAIL_INTELLIGENCE": {
    "gravatar_profile": {
      "method": "GET",
      "format": "json",
      "url": "https://en.gravatar.com/{{MD5_EMAIL}}.json",
      "extract": ["entry[0].displayName", "entry[0].photos", "entry[0].profileUrl", "entry[0].aboutMe"]
    },
    "xposedornot_breaches": {
      "method": "GET",
      "format": "json",
      "url": "https://api.xposedornot.com/v1/check-email/{{EMAIL}}",
      "extract": ["breaches", "pastebins"]
    },
    "xposedornot_analytics": {
      "method": "GET",
      "format": "json",
      "url": "https://api.xposedornot.com/v1/breach-analytics?email={{EMAIL}}",
      "extract": ["BreachMetrics.industry", "BreachMetrics.passwords_count", "BreachMetrics.risk"]
    },
    "hibp_pwned_passwords_range": {
      "method": "GET",
      "format": "text",
      "url": "https://api.pwnedpasswords.com/range/{{SHA1_PREFIX5}}",
      "extract": ["raw_hash_suffixes_with_frequency"]
    },
    "openpgp_keyserver_lookup": {
      "method": "GET",
      "format": "text",
      "url": "https://keys.openpgp.org/vks/v1/by-email/{{EMAIL}}",
      "extract": ["public_key_block", "key_fingerprint"]
    },
    "mailcheck_disposable_domain_verify": {
      "method": "GET",
      "format": "json",
      "url": "https://raw.githubusercontent.com/disposable/disposable-email-domains/master/domains.json",
      "extract": ["is_disposable_boolean"]
    },
    "skymem_domain_emails": {
      "method": "GET",
      "format": "json",
      "url": "http://www.skymem.info/api/v1/domain/{{DOMAIN}}?format=json",
      "extract": ["emails", "total_records"]
    },
    "github_commit_author_search": {
      "method": "GET",
      "format": "json",
      "headers": { "Accept": "application/vnd.github.v3+json" },
      "url": "https://api.github.com/search/commits?q=author-email:{{EMAIL}}",
      "extract": ["items[*].commit.author", "items[*].repository.full_name"]
    }
  },

  "SUB_BUCKET_02_PHONE_AND_CELLULAR": {
    "numverify_validation": {
      "method": "GET",
      "format": "json",
      "url": "http://apilayer.net/api/validate?access_key={{NUMVERIFY_KEY}}&number={{PHONE}}&format=1",
      "extract": ["carrier", "line_type", "country_name", "location"]
    },
    "opencellid_cell_lookup": {
      "method": "GET",
      "format": "json",
      "url": "http://opencellid.org/cell/get?mcc={{MCC}}&mnc={{MNC}}&lac={{LAC}}&cellid={{CID}}&format=json",
      "extract": ["lat", "lon", "range", "samples"]
    },
    "mcc_mnc_global_directory": {
      "method": "GET",
      "format": "json",
      "url": "https://raw.githubusercontent.com/pbakondy/mcc-mnc-list/master/mcc-mnc-list.json",
      "extract": ["network", "country", "mcc", "mnc", "brand"]
    },
    "google_libphonenumber_carrier_db": {
      "method": "GET",
      "format": "text",
      "url": "https://raw.githubusercontent.com/google/libphonenumber/master/resources/carrier/en/{{COUNTRY_CODE_PREFIX}}.txt",
      "extract": ["prefix_carrier_mapping"]
    },
    "whatsapp_web_probe": {
      "method": "GET",
      "format": "html",
      "url": "https://api.whatsapp.com/send?phone={{PHONE}}",
      "extract": ["meta[property='og:title']", "meta[property='og:image']"]
    },
    "telegram_link_probe": {
      "method": "GET",
      "format": "html",
      "url": "https://t.me/+{{PHONE}}",
      "extract": ["meta[property='og:title']", "meta[property='og:description']", "meta[property='og:image']"]
    },
    "opencnam_caller_id": {
      "method": "GET",
      "format": "json",
      "url": "https://api.opencnam.com/v3/phone/{{PHONE}}?format=json",
      "extract": ["name", "price"]
    }
  },

  "SUB_BUCKET_03_USERNAME_AND_SOCMINT": {
    "whatsmyname_definitions": {
      "method": "GET",
      "format": "json",
      "url": "https://raw.githubusercontent.com/WebBreacher/WhatsMyName/main/wmn-data.json",
      "extract": ["sites[*]"]
    },
    "github_user_profile": {
      "method": "GET",
      "format": "json",
      "url": "https://api.github.com/users/{{USERNAME}}",
      "extract": ["name", "company", "blog", "location", "email", "bio", "public_repos", "avatar_url"]
    },
    "github_user_events": {
      "method": "GET",
      "format": "json",
      "url": "https://api.github.com/users/{{USERNAME}}/events/public",
      "extract": ["payload.commits[*].author.email", "payload.commits[*].author.name", "repo.name"]
    },
    "gitlab_user_search": {
      "method": "GET",
      "format": "json",
      "url": "https://gitlab.com/api/v4/users?username={{USERNAME}}",
      "extract": ["0.id", "0.name", "0.web_url", "0.avatar_url", "0.state"]
    },
    "dockerhub_user_profile": {
      "method": "GET",
      "format": "json",
      "url": "https://hub.docker.com/v2/users/{{USERNAME}}/",
      "extract": ["username", "full_name", "location", "company", "profile_url"]
    },
    "dockerhub_user_repositories": {
      "method": "GET",
      "format": "json",
      "url": "https://hub.docker.com/v2/repositories/{{USERNAME}}/?page_size=100",
      "extract": ["results[*].name", "results[*].description", "results[*].last_updated"]
    },
    "npm_user_packages": {
      "method": "GET",
      "format": "json",
      "url": "https://registry.npmjs.org/-/v1/search?text=maintainer:{{USERNAME}}",
      "extract": ["objects[*].package.name", "objects[*].package.links.repository"]
    },
    "reddit_user_about": {
      "method": "GET",
      "format": "json",
      "url": "https://www.reddit.com/user/{{USERNAME}}/about.json",
      "extract": ["data.total_karma", "data.created_utc", "data.subreddit.display_name", "data.icon_img"]
    },
    "keybase_user_lookup": {
      "method": "GET",
      "format": "json",
      "url": "https://keybase.io/_/api/1.0/user/lookup.json?usernames={{USERNAME}}",
      "extract": ["them[0].proofs_summary.all", "them[0].profile.full_name", "them[0].profile.location"]
    },
    "hackernews_user": {
      "method": "GET",
      "format": "json",
      "url": "https://hacker-news.firebaseio.com/v0/user/{{USERNAME}}.json",
      "extract": ["about", "created", "karma", "submitted"]
    }
  },

  "SUB_BUCKET_04_DOMAIN_AND_DNS": {
    "crt_sh_subdomain_discovery": {
      "method": "GET",
      "format": "json",
      "url": "https://crt.sh/?q=%25.{{DOMAIN}}&output=json",
      "extract": ["name_value", "common_name", "issuer_name", "entry_timestamp"]
    },
    "certspotter_issuances": {
      "method": "GET",
      "format": "json",
      "url": "https://api.certspotter.com/v1/issuances?domain={{DOMAIN}}&include_subdomains=true&expand=dns_names",
      "extract": ["dns_names", "pubkey_sha256", "issuer"]
    },
    "cloudflare_doh_resolve_a": {
      "method": "GET",
      "format": "json",
      "headers": { "Accept": "application/dns-json" },
      "url": "https://cloudflare-dns.com/dns-query?name={{DOMAIN}}&type=A",
      "extract": ["Answer[*].data", "Answer[*].TTL"]
    },
    "cloudflare_doh_resolve_mx": {
      "method": "GET",
      "format": "json",
      "headers": { "Accept": "application/dns-json" },
      "url": "https://cloudflare-dns.com/dns-query?name={{DOMAIN}}&type=MX",
      "extract": ["Answer[*].data"]
    },
    "cloudflare_doh_resolve_txt": {
      "method": "GET",
      "format": "json",
      "headers": { "Accept": "application/dns-json" },
      "url": "https://cloudflare-dns.com/dns-query?name={{DOMAIN}}&type=TXT",
      "extract": ["Answer[*].data"]
    },
    "google_doh_resolve_any": {
      "method": "GET",
      "format": "json",
      "url": "https://dns.google/resolve?name={{DOMAIN}}&type={{RECORD_TYPE}}",
      "extract": ["Answer[*].data", "Authority[*].data"]
    },
    "quad9_doh_resolve": {
      "method": "GET",
      "format": "json",
      "headers": { "Accept": "application/dns-json" },
      "url": "https://dns.quad9.net/dns-query?name={{DOMAIN}}&type=A",
      "extract": ["Answer[*].data"]
    },
    "alienvault_otx_passive_dns": {
      "method": "GET",
      "format": "json",
      "url": "https://otx.alienvault.com/api/v1/indicators/domain/{{DOMAIN}}/passive_dns",
      "extract": ["passive_dns[*].address", "passive_dns[*].record_type", "passive_dns[*].first", "passive_dns[*].last"]
    },
    "alienvault_otx_domain_geo": {
      "method": "GET",
      "format": "json",
      "url": "https://otx.alienvault.com/api/v1/indicators/domain/{{DOMAIN}}/geo",
      "extract": ["country_name", "city", "latitude", "longitude"]
    },
    "hackertarget_dns_lookup": {
      "method": "GET",
      "format": "text",
      "url": "https://api.hackertarget.com/dnslookup/?q={{DOMAIN}}",
      "extract": ["raw_dns_records"]
    },
    "hackertarget_zone_transfer": {
      "method": "GET",
      "format": "text",
      "url": "https://api.hackertarget.com/zonetransfer/?q={{DOMAIN}}",
      "extract": ["axfr_zone_data"]
    },
    "hackertarget_host_search": {
      "method": "GET",
      "format": "text",
      "url": "https://api.hackertarget.com/hostsearch/?q={{DOMAIN}}",
      "extract": ["subdomain_ip_pairs"]
    },
    "robtex_forward_pdns": {
      "method": "GET",
      "format": "json",
      "url": "https://freeapi.robtex.com/pdns/forward/{{DOMAIN}}",
      "extract": ["rrdata", "rrtype", "time_first", "time_last"]
    },
    "anubis_subdomain_db": {
      "method": "GET",
      "format": "json",
      "url": "https://jldc.me/anubis/subdomains/{{DOMAIN}}",
      "extract": ["subdomains_array"]
    },
    "wayback_cdx_all_endpoints": {
      "method": "GET",
      "format": "json",
      "url": "http://web.archive.org/cdx/search/cdx?url=*.{{DOMAIN}}/*&output=json&fl=original&collapse=urlkey",
      "extract": ["original_urls_array"]
    }
  },

  "SUB_BUCKET_05_IP_AND_NETWORK_INFRA": {
    "shodan_internetdb_open_ports": {
      "method": "GET",
      "format": "json",
      "url": "https://internetdb.shodan.io/{{IP}}",
      "extract": ["ports", "cves", "hostnames", "vulns", "tags"]
    },
    "bgpview_ip_details": {
      "method": "GET",
      "format": "json",
      "url": "https://api.bgpview.io/ip/{{IP}}",
      "extract": ["data.asn.asn", "data.asn.name", "data.asn.country_code", "data.ptr_record"]
    },
    "bgpview_asn_prefixes": {
      "method": "GET",
      "format": "json",
      "url": "https://api.bgpview.io/asn/{{ASN}}/prefixes",
      "extract": ["data.ipv4_prefixes[*].prefix", "data.ipv6_prefixes[*].prefix"]
    },
    "bgpview_asn_peers": {
      "method": "GET",
      "format": "json",
      "url": "https://api.bgpview.io/asn/{{ASN}}/peers",
      "extract": ["data.ipv4_peers[*].asn", "data.ipv4_peers[*].name"]
    },
    "greynoise_community_scanner_check": {
      "method": "GET",
      "format": "json",
      "url": "https://api.greynoise.io/v3/community/{{IP}}",
      "extract": ["noise", "riot", "classification", "name", "last_seen"]
    },
    "ip_api_detailed_geolocation": {
      "method": "GET",
      "format": "json",
      "url": "http://ip-api.com/json/{{IP}}?fields=status,message,country,countryCode,region,city,zip,lat,lon,timezone,isp,org,as,query",
      "extract": ["country", "region", "city", "lat", "lon", "isp", "org", "as"]
    },
    "rdap_arin_ip_whois": {
      "method": "GET",
      "format": "json",
      "url": "https://rdap.arin.net/registry/ip/{{IP}}",
      "extract": ["name", "handle", "startAddress", "endAddress", "entities"]
    },
    "rdap_ripe_ip_whois": {
      "method": "GET",
      "format": "json",
      "url": "https://rdap.db.ripe.net/ip/{{IP}}",
      "extract": ["name", "handle", "entities"]
    },
    "peeringdb_network_asn": {
      "method": "GET",
      "format": "json",
      "url": "https://www.peeringdb.com/api/net?asn={{ASN}}",
      "extract": ["data[0].id", "data[0].name", "data[0].website", "data[0].looking_glass"]
    },
    "ripe_stat_routing_status": {
      "method": "GET",
      "format": "json",
      "url": "https://stat.ripe.net/data/routing-status/data.json?resource={{IP}}",
      "extract": ["data.first_seen", "data.last_seen", "data.origins"]
    },
    "hackertarget_reverse_ip": {
      "method": "GET",
      "format": "text",
      "url": "https://api.hackertarget.com/reverseiplookup/?q={{IP}}",
      "extract": ["hosted_domains_list"]
    },
    "hackertarget_as_lookup": {
      "method": "GET",
      "format": "text",
      "url": "https://api.hackertarget.com/aslookup/?q={{IP}}",
      "extract": ["as_number", "ip_range"]
    }
  },

  "SUB_BUCKET_06_CLOUD_STORAGE_AND_SECRETS": {
    "aws_s3_bucket_probe_direct": {
      "method": "GET",
      "format": "xml",
      "url": "https://{{BUCKET_NAME}}.s3.amazonaws.com/?list-type=2",
      "extract": ["ListBucketResult.Contents[*].Key", "ListBucketResult.Name"]
    },
    "aws_s3_virtual_host_probe": {
      "method": "GET",
      "format": "xml",
      "url": "https://s3.amazonaws.com/{{BUCKET_NAME}}/",
      "extract": ["ListBucketResult.Contents[*].Key"]
    },
    "azure_blob_container_probe": {
      "method": "GET",
      "format": "xml",
      "url": "https://{{ACCOUNT_NAME}}.blob.core.windows.net/{{CONTAINER_NAME}}?restype=container&comp=list",
      "extract": ["EnumerationResults.Blobs.Blob[*].Name", "EnumerationResults.Blobs.Blob[*].Url"]
    },
    "gcp_storage_bucket_probe": {
      "method": "GET",
      "format": "xml",
      "url": "https://storage.googleapis.com/{{BUCKET_NAME}}/",
      "extract": ["ListBucketResult.Contents[*].Key"]
    },
    "digitalocean_spaces_probe": {
      "method": "GET",
      "format": "xml",
      "url": "https://{{BUCKET_NAME}}.{{REGION}}.digitaloceanspaces.com/",
      "extract": ["ListBucketResult.Contents[*].Key"]
    },
    "linode_object_storage_probe": {
      "method": "GET",
      "format": "xml",
      "url": "https://{{BUCKET_NAME}}.{{REGION}}.linodeobjects.com/",
      "extract": ["ListBucketResult.Contents[*].Key"]
    },
    "wasabi_storage_bucket_probe": {
      "method": "GET",
      "format": "xml",
      "url": "https://{{BUCKET_NAME}}.s3.{{REGION}}.wasabisys.com/",
      "extract": ["ListBucketResult.Contents[*].Key"]
    },
    "github_code_secrets_env": {
      "method": "GET",
      "format": "json",
      "headers": { "Accept": "application/vnd.github.v3+json" },
      "url": "https://api.github.com/search/code?q={{DOMAIN}}+filename:.env",
      "extract": ["items[*].path", "items[*].html_url", "items[*].repository.full_name"]
    },
    "github_code_secrets_keys": {
      "method": "GET",
      "format": "json",
      "headers": { "Accept": "application/vnd.github.v3+json" },
      "url": "https://api.github.com/search/code?q={{DOMAIN}}+password+OR+api_key+OR+secret",
      "extract": ["items[*].path", "items[*].html_url", "items[*].repository.full_name"]
    }
  },

  "SUB_BUCKET_07_THREAT_INTEL_AND_MALWARE": {
    "urlhaus_host_lookup": {
      "method": "GET",
      "format": "json",
      "url": "https://urlhaus-api.abuse.ch/v1/host/{{HOST}}/",
      "extract": ["query_status", "urls[*].url", "urls[*].url_status", "urls[*].threat"]
    },
    "urlhaus_recent_payloads": {
      "method": "GET",
      "format": "json",
      "url": "https://urlhaus-api.abuse.ch/v1/payloads/recent/",
      "extract": ["payloads[*].sha256_hash", "payloads[*].file_type", "payloads[*].signature"]
    },
    "threatfox_ioc_search": {
      "method": "POST",
      "format": "json",
      "url": "https://threatfox-api.abuse.ch/api/v1/",
      "body": "{\"query\":\"search_ioc\",\"search_term\":\"{{IOC}}\"}",
      "extract": ["data[*].ioc", "data[*].threat_type", "data[*].malware_printable", "data[*].confidence_level"]
    },
    "malwarebazaar_hash_lookup": {
      "method": "POST",
      "format": "json",
      "url": "https://mb-api.abuse.ch/api/v1/",
      "body": "query=get_info&hash={{HASH}}",
      "extract": ["data[0].file_name", "data[0].file_type", "data[0].signature", "data[0].imphash", "data[0].delivery_method"]
    },
    "malwarebazaar_recent_samples": {
      "method": "POST",
      "format": "json",
      "url": "https://mb-api.abuse.ch/api/v1/",
      "body": "query=get_recent&selector=time",
      "extract": ["data[*].sha256_hash", "data[*].file_type", "data[*].signature"]
    },
    "feodotracker_active_botnets": {
      "method": "GET",
      "format": "json",
      "url": "https://feodotracker.abuse.ch/downloads/ipblocklist_recommended.json",
      "extract": ["[*].ip_address", "[*].malware", "[*].status", "[*].port"]
    },
    "abuse_ch_sslbl_ip_blacklist": {
      "method": "GET",
      "format": "json",
      "url": "https://sslbl.abuse.ch/blacklist/sslipblacklist.json",
      "extract": ["[*].ip_address", "[*].listing_reason", "[*].port"]
    },
    "alienvault_otx_ip_general": {
      "method": "GET",
      "format": "json",
      "url": "https://otx.alienvault.com/api/v1/indicators/IPv4/{{IP}}/general",
      "extract": ["pulse_info.count", "pulse_info.pulses[*].name", "pulse_info.pulses[*].tags"]
    },
    "alienvault_otx_file_hash": {
      "method": "GET",
      "format": "json",
      "url": "https://otx.alienvault.com/api/v1/indicators/file/{{HASH}}/general",
      "extract": ["pulse_info.pulses[*].name", "analysis.plugins.cuckoo.result"]
    },
    "openphish_live_feed": {
      "method": "GET",
      "format": "text",
      "url": "https://openphish.com/feed.txt",
      "extract": ["phishing_urls_array"]
    },
    "phishstats_domain_query": {
      "method": "GET",
      "format": "json",
      "url": "https://phishstats.info:2096/api/v1/phishing?_where=(url,like,~{{DOMAIN}}~)",
      "extract": ["[*].url", "[*].ip", "[*].score", "[*].countrycode"]
    }
  },

  "SUB_BUCKET_08_VULNERABILITY_AND_CVES": {
    "nvd_nist_cve_lookup": {
      "method": "GET",
      "format": "json",
      "url": "https://services.nvd.nist.gov/rest/json/cves/2.0?cveId={{CVE_ID}}",
      "extract": [
        "vulnerabilities[0].cve.descriptions[*].value",
        "vulnerabilities[0].cve.metrics.cvssMetricV31[*].cvssData.baseScore",
        "vulnerabilities[0].cve.weaknesses[*].description[*].value"
      ]
    },
    "first_epss_exploit_prediction": {
      "method": "GET",
      "format": "json",
      "url": "https://api.first.org/data/v1/epss?cve={{CVE_ID}}",
      "extract": ["data[0].epss", "data[0].percentile", "data[0].date"]
    },
    "cisa_known_exploited_vulns": {
      "method": "GET",
      "format": "json",
      "url": "https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json",
      "extract": ["vulnerabilities[?cveID=='{{CVE_ID}}'].vendorProject", "vulnerabilities[?cveID=='{{CVE_ID}}'].product", "vulnerabilities[?cveID=='{{CVE_ID}}'].requiredAction"]
    },
    "osv_dev_package_vulnerabilities": {
      "method": "POST",
      "format": "json",
      "url": "https://api.osv.dev/v1/query",
      "body": "{\"package\":{\"name\":\"{{PACKAGE_NAME}}\",\"ecosystem\":\"{{ECOSYSTEM}}\"}}",
      "extract": ["vulns[*].id", "vulns[*].summary", "vulns[*].severity", "vulns[*].aliases"]
    },
    "osv_dev_vuln_id_lookup": {
      "method": "GET",
      "format": "json",
      "url": "https://api.osv.dev/v1/vulns/{{VULN_ID}}",
      "extract": ["summary", "details", "affected[*].package.name", "affected[*].ranges"]
    },
    "circl_cve_details": {
      "method": "GET",
      "format": "json",
      "url": "https://cve.circl.lu/api/cve/{{CVE_ID}}",
      "extract": ["summary", "cvss", "capec", "references", "vulnerable_configuration"]
    }
  },

  "SUB_BUCKET_09_APT_AND_ADVERSARY_GROUPS": {
    "mitre_attack_enterprise_matrix": {
      "method": "GET",
      "format": "json",
      "url": "https://raw.githubusercontent.com/mitre/cti/master/enterprise-attack/enterprise-attack.json",
      "extract": [
        "objects[?type=='intrusion-set'].name",
        "objects[?type=='intrusion-set'].aliases",
        "objects[?type=='intrusion-set'].description"
      ]
    },
    "ransomwatch_threat_groups": {
      "method": "GET",
      "format": "json",
      "url": "https://raw.githubusercontent.com/joshhighet/ransomwatch/main/groups.json",
      "extract": ["[*].name", "[*].captcha", "[*].locations", "[*].parser"]
    },
    "threatminer_actor_search": {
      "method": "GET",
      "format": "json",
      "url": "https://api.threatminer.org/v2/actor.php?q={{APT_NAME}}&rt=1",
      "extract": ["results[*].is_domain", "results[*].is_ip"]
    },
    "cybermonitor_apt_groups_mapping": {
      "method": "GET",
      "format": "json",
      "url": "https://raw.githubusercontent.com/CyberMonitor/APT_CyberCriminal_Campagin_Collections/master/apt_groups.json",
      "extract": ["[*].group_name", "[*].aka", "[*].country", "[*].tools"]
    }
  },

  "SUB_BUCKET_10_DARKWEB_AND_LEAK_MONITORING": {
    "ransomwatch_recent_victims_feed": {
      "method": "GET",
      "format": "json",
      "url": "https://raw.githubusercontent.com/joshhighet/ransomwatch/main/posts.json",
      "extract": ["[*].post_title", "[*].group_name", "[*].discovered", "[*].description"]
    },
    "ahmia_clearnet_onion_index": {
      "method": "GET",
      "format": "html",
      "url": "https://ahmia.fi/search/?q={{KEYWORD}}",
      "extract": ["li.result h4 a", "li.result p"]
    },
    "tor_relay_exit_nodes": {
      "method": "GET",
      "format": "json",
      "url": "https://onionoo.torproject.org/details?type=relay&running=true",
      "extract": ["relays[*].nickname", "relays[*].fingerprint", "relays[*].exit_addresses"]
    },
    "tor_bulk_exit_list_raw": {
      "method": "GET",
      "format": "text",
      "url": "https://check.torproject.org/torbulkexitlist",
      "extract": ["exit_ip_list_array"]
    },
    "github_events_gist_stream": {
      "method": "GET",
      "format": "json",
      "headers": { "Accept": "application/vnd.github.v3+json" },
      "url": "https://api.github.com/events",
      "extract": ["[*].type=GistEvent.payload.gist.html_url", "[*].type=GistEvent.payload.gist.description"]
    },
    "botvrij_malicious_domain_iocs": {
      "method": "GET",
      "format": "text",
      "url": "https://www.botvrij.eu/data/ioclist.domain",
      "extract": ["ioc_domain_records"]
    }
  }
}
```