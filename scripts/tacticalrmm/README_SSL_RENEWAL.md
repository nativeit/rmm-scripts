# Tactical RMM - Automated SSL Certificate Renewal

This directory contains scripts for automatically renewing SSL certificates for Tactical RMM using Let's Encrypt and Cloudflare DNS validation.

## Overview

The solution consists of two main scripts:

1. **`setup_ssl_renewal.sh`** - One-time setup script that:
   - Installs certbot and the Cloudflare DNS plugin
   - Configures Cloudflare API credentials
   - Tests the renewal process
   - Sets up automatic renewal via cron

2. **`auto_ssl_renew.sh`** - The renewal script that:
   - Checks current certificate expiration status
   - Renews certificates when they're within 30 days of expiry
   - Uses Cloudflare DNS-01 challenge for wildcard domain validation
   - Automatically reloads the web server after renewal
   - Logs all operations

## Features

- ✅ **Wildcard Certificate Support**: Handles `*.desk.nativeit.net` and `desk.nativeit.net`
- ✅ **Cloudflare DNS Validation**: Fully automated DNS-01 challenge using Cloudflare API
- ✅ **Smart Renewal**: Only renews when certificate expires within 30 days
- ✅ **Safe Testing**: Dry-run mode to test without making changes
- ✅ **Automatic Deployment**: Reloads web server after successful renewal
- ✅ **Comprehensive Logging**: All operations logged to `/var/log/tacticalrmm_ssl_renew.log`
- ✅ **Cron Integration**: Automatic weekly checks for renewal
- ✅ **Error Handling**: Robust error checking and informative messages

## Prerequisites

- Root access to the Tactical RMM server
- Domain `desk.nativeit.net` managed by Cloudflare
- Cloudflare account with API access

## Installation

### Step 1: Run the Setup Script

```bash
cd /path/to/tacticalrmm/scripts/tacticalrmm
sudo chmod +x setup_ssl_renewal.sh
sudo ./setup_ssl_renewal.sh
```

### Step 2: Configure Cloudflare API Credentials

The setup script will guide you through configuring your Cloudflare credentials.

#### Option A: API Token (Recommended)

1. Log in to https://dash.cloudflare.com
2. Go to **My Profile** → **API Tokens**
3. Click **Create Token**
4. Use the **Edit zone DNS** template
5. Under **Zone Resources**, select `desk.nativeit.net`
6. Click **Continue to summary** → **Create Token**
7. Copy the token

Edit `/root/.secrets/cloudflare.ini`:
```ini
dns_cloudflare_api_token = your_actual_token_here
```

#### Option B: Global API Key (Legacy)

Edit `/root/.secrets/cloudflare.ini`:
```ini
dns_cloudflare_email = sdavis@nativeit.net
dns_cloudflare_api_key = your_global_api_key_here
```

### Step 3: Test the Configuration

The setup script will automatically run a dry-run test. You can also test manually:

```bash
sudo /path/to/tacticalrmm/scripts/tacticalrmm/auto_ssl_renew.sh --dry-run
```

## Usage

### Manual Certificate Renewal

Force an immediate renewal:
```bash
sudo /path/to/tacticalrmm/scripts/tacticalrmm/auto_ssl_renew.sh --force-renew
```

### Test Renewal Process

Test without making changes:
```bash
sudo /path/to/tacticalrmm/scripts/tacticalrmm/auto_ssl_renew.sh --dry-run
```

### Check Certificate Status

View current certificate expiration:
```bash
sudo openssl x509 -in /etc/letsencrypt/live/desk.nativeit.net/fullchain.pem -noout -dates
```

### View Renewal Logs

```bash
sudo tail -f /var/log/tacticalrmm_ssl_renew.log
```

## Automatic Renewal

The setup script configures a cron job that runs every Sunday at 3 AM:

```
0 3 * * 0 /path/to/auto_ssl_renew.sh >> /var/log/tacticalrmm_ssl_renew.log 2>&1
```

To modify the schedule:
```bash
sudo crontab -e
```

Common cron schedules:
- Daily at 3 AM: `0 3 * * *`
- Every Sunday at 3 AM: `0 3 * * 0`
- First day of month at 3 AM: `0 3 1 * *`

## File Structure

```
/home/native/dev/library/tacticalrmm/scripts/tacticalrmm/
├── auto_ssl_renew.sh          # Main renewal script
├── setup_ssl_renewal.sh       # One-time setup script
├── certbot_update.sh          # Your original manual command (kept for reference)
└── README_SSL_RENEWAL.md      # This file
```

```
/root/.secrets/
└── cloudflare.ini             # Cloudflare API credentials (secure, 600 permissions)
```

```
/etc/letsencrypt/live/desk.nativeit.net/
├── fullchain.pem              # Full certificate chain
├── privkey.pem                # Private key
├── cert.pem                   # Certificate only
└── chain.pem                  # Chain only
```

## How It Works

### DNS-01 Challenge Process

1. **Certificate Check**: Script checks if certificate needs renewal (< 30 days until expiry)
2. **DNS Record Creation**: Certbot requests a challenge from Let's Encrypt
3. **Cloudflare API**: Plugin automatically creates TXT record `_acme-challenge.desk.nativeit.net`
4. **Propagation Wait**: Script waits 60 seconds for DNS propagation
5. **Validation**: Let's Encrypt verifies DNS record
6. **Certificate Issuance**: New certificate is issued and saved
7. **DNS Cleanup**: Challenge TXT record is automatically removed
8. **Service Reload**: Web server is reloaded to use new certificate

### Why DNS-01 Challenge?

The DNS-01 challenge is used instead of HTTP-01 because:
- ✅ Required for wildcard certificates (`*.desk.nativeit.net`)
- ✅ Works even if ports 80/443 are not publicly accessible
- ✅ Fully automated with Cloudflare API integration
- ✅ No manual intervention required

## Troubleshooting

### Certificate Renewal Fails

**Check logs:**
```bash
sudo tail -100 /var/log/tacticalrmm_ssl_renew.log
sudo tail -100 /var/log/letsencrypt/letsencrypt.log
```

**Common issues:**

1. **Invalid Cloudflare API Token**
   - Verify token has DNS:Edit permissions
   - Ensure token is for the correct zone
   - Check token hasn't expired

2. **DNS Propagation Issues**
   - Increase propagation time in script (line with `--dns-cloudflare-propagation-seconds`)
   - Default is 60 seconds, try 120

3. **Rate Limiting**
   - Let's Encrypt has rate limits (5 certificates per domain per week)
   - Use `--dry-run` for testing
   - See: https://letsencrypt.org/docs/rate-limits/

4. **Domain Not in Cloudflare**
   - Verify `desk.nativeit.net` is managed by Cloudflare
   - Check nameservers: `dig NS desk.nativeit.net`

### Web Server Not Reloading

Check if the service name is correct in the script:
```bash
sudo systemctl status nginx
# or
sudo systemctl status apache2
```

Edit `auto_ssl_renew.sh` and update the `TRMM_SERVICE` variable if needed.

### Permission Issues

Ensure credentials file has correct permissions:
```bash
sudo chmod 600 /root/.secrets/cloudflare.ini
```

## Security Considerations

- ✅ Cloudflare credentials stored in `/root/.secrets/` with 600 permissions
- ✅ API Token method preferred over Global API Key (least privilege)
- ✅ Credentials file excluded from version control
- ✅ All operations logged for audit trail
- ✅ Script requires root privileges (certificate management)

## Certificate Paths

After successful renewal, certificates are located at:

```
/etc/letsencrypt/live/desk.nativeit.net/
├── fullchain.pem  → Use for: nginx ssl_certificate
├── privkey.pem    → Use for: nginx ssl_certificate_key
├── cert.pem       → Certificate only (rarely needed)
└── chain.pem      → Intermediate certificates only
```

### Nginx Configuration Example

```nginx
server {
    listen 443 ssl http2;
    server_name *.desk.nativeit.net desk.nativeit.net;
    
    ssl_certificate /etc/letsencrypt/live/desk.nativeit.net/fullchain.pem;
    ssl_certificate_key /etc/letsencrypt/live/desk.nativeit.net/privkey.pem;
    
    # ... rest of configuration
}
```

## Migration from Manual Process

If you were previously using the manual certbot command in `certbot_update.sh`:

```bash
# Old manual command (no longer needed):
sudo certbot certonly --manual -d *.desk.nativeit.net --agree-tos --no-bootstrap --preferred-challenges dns -m sdavis@nativeit.net --no-eff-

# New automated process:
sudo /path/to/auto_ssl_renew.sh
```

The automated script handles everything the manual command did, plus:
- Automatic DNS record management (no manual TXT record creation)
- Certificate expiration checking
- Service reload after renewal
- Comprehensive logging
- Scheduled automatic renewals

## Support

For issues or questions:

1. Check the logs: `/var/log/tacticalrmm_ssl_renew.log`
2. Review certbot logs: `/var/log/letsencrypt/letsencrypt.log`
3. Test with dry-run: `auto_ssl_renew.sh --dry-run`
4. Verify Cloudflare credentials and API token permissions

## References

- [Certbot Documentation](https://eff-certbot.readthedocs.io/)
- [Certbot Cloudflare Plugin](https://certbot-dns-cloudflare.readthedocs.io/)
- [Cloudflare API Documentation](https://developers.cloudflare.com/api/)
- [Let's Encrypt Rate Limits](https://letsencrypt.org/docs/rate-limits/)
- [Tactical RMM Documentation](https://docs.tacticalrmm.com/)

## License

Part of the Tactical RMM project.
