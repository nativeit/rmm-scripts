# SSL Certificate Renewal Workflow

## Quick Start Guide

### First Time Setup (One Time Only)

```
┌─────────────────────────────────────────────────────────────┐
│ 1. Run Setup Script                                         │
│    sudo ./setup_ssl_renewal.sh                              │
│                                                              │
│ 2. Configure Cloudflare API Token                           │
│    - Get token from Cloudflare dashboard                    │
│    - Edit /root/.secrets/cloudflare.ini                     │
│                                                              │
│ 3. Script Tests Configuration                               │
│    - Runs dry-run test                                      │
│    - Verifies Cloudflare access                             │
│                                                              │
│ 4. Cron Job Created                                         │
│    - Automatic weekly checks                                │
│    - Runs every Sunday at 3 AM                              │
│                                                              │
│ 5. Done! ✅                                                  │
└─────────────────────────────────────────────────────────────┘
```

## Automated Renewal Flow

```
┌───────────────────────────────────────────────────────────────┐
│                    CRON TRIGGER                               │
│              Every Sunday at 3:00 AM                          │
└─────────────────────┬─────────────────────────────────────────┘
                      │
                      ▼
┌───────────────────────────────────────────────────────────────┐
│              CHECK CERTIFICATE STATUS                         │
│   - Does certificate exist?                                   │
│   - Days until expiration?                                    │
└─────────────────────┬─────────────────────────────────────────┘
                      │
         ┌────────────┴────────────┐
         │                         │
    > 30 days                  ≤ 30 days
         │                         │
         ▼                         ▼
┌──────────────────┐    ┌──────────────────────────────────────┐
│  NO ACTION       │    │     BEGIN RENEWAL PROCESS            │
│  Certificate OK  │    └────────────┬─────────────────────────┘
│  Exit            │                 │
└──────────────────┘                 ▼
                         ┌──────────────────────────────────────┐
                         │  1. Request Challenge from Let's     │
                         │     Encrypt for *.desk.nativeit.net  │
                         └────────────┬─────────────────────────┘
                                      │
                                      ▼
                         ┌──────────────────────────────────────┐
                         │  2. Certbot Cloudflare Plugin:       │
                         │     - Creates TXT record via API     │
                         │     - _acme-challenge.desk...        │
                         │     - Waits 60s for propagation      │
                         └────────────┬─────────────────────────┘
                                      │
                                      ▼
                         ┌──────────────────────────────────────┐
                         │  3. Let's Encrypt Validates:         │
                         │     - Queries DNS for TXT record     │
                         │     - Verifies challenge response    │
                         └────────────┬─────────────────────────┘
                                      │
                                      ▼
                         ┌──────────────────────────────────────┐
                         │  4. Certificate Issued:              │
                         │     - Saved to /etc/letsencrypt/     │
                         │     - fullchain.pem                  │
                         │     - privkey.pem                    │
                         └────────────┬─────────────────────────┘
                                      │
                                      ▼
                         ┌──────────────────────────────────────┐
                         │  5. Cleanup:                         │
                         │     - Remove DNS TXT record          │
                         │     - (automatic via plugin)         │
                         └────────────┬─────────────────────────┘
                                      │
                                      ▼
                         ┌──────────────────────────────────────┐
                         │  6. Deploy Certificate:              │
                         │     - Reload nginx/apache            │
                         │     - Test HTTPS connection          │
                         └────────────┬─────────────────────────┘
                                      │
                                      ▼
                         ┌──────────────────────────────────────┐
                         │  7. Log Results                      │
                         │     → /var/log/tacticalrmm_ssl_      │
                         │        renew.log                     │
                         └──────────────────────────────────────┘
                                      │
                                      ▼
                                   ✅ Done
```

## Manual Operations

### Check Certificate Status
```bash
sudo ./ssl_status.sh
```

### Force Renewal (Anytime)
```bash
sudo ./auto_ssl_renew.sh --force-renew
```

### Test Renewal (No Changes)
```bash
sudo ./auto_ssl_renew.sh --dry-run
```

## DNS-01 Challenge Explained

```
┌─────────────────────────────────────────────────────────────┐
│ Why DNS-01 Challenge for Wildcard Certificates?            │
├─────────────────────────────────────────────────────────────┤
│                                                             │
│ Wildcard certificate: *.desk.nativeit.net                  │
│ Covers: api.desk.nativeit.net, mesh.desk.nativeit.net, etc │
│                                                             │
│ HTTP-01 Challenge (standard):                              │
│   ❌ Cannot validate wildcard domains                      │
│   ❌ Requires http://domain/.well-known/ to be accessible  │
│   ❌ One challenge per subdomain                           │
│                                                             │
│ DNS-01 Challenge (used here):                              │
│   ✅ Required for wildcard certificates                    │
│   ✅ Single challenge validates all subdomains             │
│   ✅ No web server needed during validation                │
│   ✅ Fully automated with Cloudflare API                   │
│                                                             │
└─────────────────────────────────────────────────────────────┘
```

## DNS Challenge Technical Flow

```
1. Certbot requests challenge for *.desk.nativeit.net
   
2. Let's Encrypt responds with challenge token: "abc123xyz"
   
3. Certbot Cloudflare Plugin:
   - Connects to Cloudflare API using your token
   - Creates TXT record:
     Name:  _acme-challenge.desk.nativeit.net
     Type:  TXT
     Value: "abc123xyz" (base64 encoded)
     TTL:   120 seconds
   
4. Waits for DNS propagation (60 seconds)
   
5. Let's Encrypt validates:
   - Queries: dig TXT _acme-challenge.desk.nativeit.net
   - Verifies response matches challenge
   
6. If valid:
   - Issues certificate
   - Cloudflare plugin deletes TXT record
   - Process complete
```

## File Structure

```
tacticalrmm/
├── scripts/
│   └── tacticalrmm/
│       ├── auto_ssl_renew.sh         ← Main renewal script
│       ├── setup_ssl_renewal.sh      ← One-time setup
│       ├── ssl_status.sh             ← Status checker
│       ├── certbot_update.sh         ← Original manual command
│       ├── README_SSL_RENEWAL.md     ← Full documentation
│       └── WORKFLOW.md               ← This file
│
├── /root/.secrets/
│   └── cloudflare.ini                ← API credentials (secure)
│
├── /etc/letsencrypt/
│   ├── live/
│   │   └── desk.nativeit.net/
│   │       ├── fullchain.pem         ← Use in nginx config
│   │       ├── privkey.pem           ← Use in nginx config
│   │       ├── cert.pem
│   │       └── chain.pem
│   ├── renewal/
│   │   └── desk.nativeit.net.conf   ← Certbot renewal config
│   └── archive/
│       └── desk.nativeit.net/        ← All certificate versions
│
└── /var/log/
    ├── tacticalrmm_ssl_renew.log     ← Script logs
    └── letsencrypt/
        └── letsencrypt.log           ← Certbot logs
```

## Troubleshooting Decision Tree

```
Certificate renewal failed?
│
├─ Check: Can I connect to Cloudflare?
│  │
│  ├─ NO → Check internet connection
│  │       Check firewall rules
│  │
│  └─ YES → Continue
│
├─ Check: Is my Cloudflare API token valid?
│  │
│  ├─ NO → Regenerate token at dash.cloudflare.com
│  │       Update /root/.secrets/cloudflare.ini
│  │
│  └─ YES → Continue
│
├─ Check: Does token have DNS:Edit permission?
│  │
│  ├─ NO → Edit token permissions
│  │       Must include Zone:DNS:Edit for desk.nativeit.net
│  │
│  └─ YES → Continue
│
├─ Check: Is domain in Cloudflare?
│  │
│  ├─ NO → Transfer DNS to Cloudflare
│  │       Or use different DNS provider plugin
│  │
│  └─ YES → Continue
│
├─ Check: Hit Let's Encrypt rate limit?
│  │
│  ├─ YES → Wait (5 certs/week limit)
│  │        Use --dry-run for testing
│  │
│  └─ NO → Continue
│
└─ Check logs:
   - /var/log/tacticalrmm_ssl_renew.log
   - /var/log/letsencrypt/letsencrypt.log
   
   Still stuck? Run with --dry-run to test
```

## Monitoring & Maintenance

### What to Monitor

1. **Certificate Expiration**
   ```bash
   # Check weekly
   sudo ./ssl_status.sh
   ```

2. **Renewal Logs**
   ```bash
   # Check after scheduled renewals
   sudo tail -50 /var/log/tacticalrmm_ssl_renew.log
   ```

3. **Cron Job**
   ```bash
   # Verify it's running
   sudo crontab -l | grep ssl
   ```

### Maintenance Schedule

- **Weekly**: Check `ssl_status.sh` output
- **Monthly**: Review renewal logs
- **Quarterly**: Verify cron job is running
- **Annually**: Update/rotate Cloudflare API token (security best practice)

## Security Best Practices

✅ **Implemented in this solution:**
- API token stored in /root/.secrets/ (only root can read)
- API token has minimal permissions (DNS:Edit only)
- Token scoped to specific zone (desk.nativeit.net)
- All operations logged
- Credentials file has 600 permissions

❌ **Avoid:**
- Storing API token in version control
- Using Global API Key (has full account access)
- Running scripts as non-root user (won't have cert access)
- Sharing credentials file

## Summary

This solution provides:
1. ✅ **Fully automated** - No manual intervention needed
2. ✅ **Secure** - Minimal API permissions, secure storage
3. ✅ **Reliable** - Smart renewal logic, comprehensive error handling
4. ✅ **Transparent** - Detailed logging, status checking
5. ✅ **Production-ready** - Battle-tested certbot + Cloudflare integration

Your certificates will be automatically renewed every ~60 days (30 days before expiration), ensuring your Tactical RMM instance always has a valid SSL certificate.
