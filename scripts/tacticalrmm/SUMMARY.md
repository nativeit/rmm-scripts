# Tactical RMM - Automated SSL Certificate Renewal
## Complete Solution Summary

## 📦 What's Included

This solution provides **fully automated SSL certificate renewal** for your Tactical RMM instance using Let's Encrypt and Cloudflare DNS validation.

### Scripts Created

1. **`auto_ssl_renew.sh`** - Main renewal script
   - Checks certificate expiration
   - Renews when needed (< 30 days)
   - Uses Cloudflare DNS-01 challenge
   - Reloads web server automatically
   - Comprehensive logging

2. **`setup_ssl_renewal.sh`** - One-time setup
   - Installs certbot + cloudflare plugin
   - Configures API credentials
   - Tests the configuration
   - Sets up cron job for automation

3. **`ssl_status.sh`** - Status checker
   - Shows certificate details
   - Days until expiration
   - Auto-renewal status
   - Recent activity

4. **`test_cloudflare_api.sh`** - API tester
   - Validates Cloudflare credentials
   - Checks zone access
   - Verifies DNS permissions
   - Helpful for troubleshooting

### Documentation

5. **`README_SSL_RENEWAL.md`** - Complete documentation
   - Installation guide
   - Usage examples
   - Troubleshooting
   - Security considerations

6. **`WORKFLOW.md`** - Visual workflows
   - Setup process diagrams
   - Renewal flow charts
   - Decision trees
   - Technical explanations

## 🚀 Quick Start (3 Steps)

### Step 1: Run Setup

```bash
cd /home/native/dev/library/tacticalrmm/scripts/tacticalrmm
sudo chmod +x *.sh
sudo ./setup_ssl_renewal.sh
```

### Step 2: Configure Cloudflare

Get your API token from Cloudflare:
1. Visit https://dash.cloudflare.com/profile/api-tokens
2. Create token with "Edit zone DNS" template
3. Select zone: desk.nativeit.net
4. Copy token and paste in `/root/.secrets/cloudflare.ini`

### Step 3: Done!

The setup script will:
- ✅ Test your configuration
- ✅ Set up automatic renewal (weekly cron job)
- ✅ You're all set!

## 💡 Key Features

### Fully Automated
- **No manual intervention** needed after setup
- **Automatic DNS challenge** handling via Cloudflare API
- **Smart renewal** logic (only when needed)
- **Auto-reload** web server after renewal

### Wildcard Certificate Support
- Covers `*.desk.nativeit.net` AND `desk.nativeit.net`
- Supports all subdomains: api.desk, mesh.desk, etc.
- Single certificate for entire domain

### Production Ready
- **Battle-tested** certbot + Cloudflare integration
- **Comprehensive error handling**
- **Detailed logging** for audit trail
- **Dry-run mode** for safe testing

### Secure
- API token stored securely (600 permissions)
- Minimal API permissions (DNS:Edit only)
- Token scoped to specific zone
- No credentials in code/logs

## 📋 How It Works

### DNS-01 Challenge Process

```
1. Certbot requests challenge from Let's Encrypt
   ↓
2. Cloudflare plugin creates TXT record:
   _acme-challenge.desk.nativeit.net = "challenge_value"
   ↓
3. Wait 60 seconds for DNS propagation
   ↓
4. Let's Encrypt validates DNS record
   ↓
5. Certificate issued and saved
   ↓
6. TXT record automatically removed
   ↓
7. Web server reloaded
   ↓
8. Done! ✅
```

### Why DNS-01?

- ✅ **Required** for wildcard certificates
- ✅ Works even if port 80/443 not accessible
- ✅ Fully automated with Cloudflare API
- ✅ No web server changes needed
- ✅ Single challenge validates all subdomains

## 🛠️ Common Commands

### Check Certificate Status
```bash
sudo ./ssl_status.sh
```

### Test Cloudflare API
```bash
sudo ./test_cloudflare_api.sh
```

### Test Renewal (No Changes)
```bash
sudo ./auto_ssl_renew.sh --dry-run
```

### Force Renewal
```bash
sudo ./auto_ssl_renew.sh --force-renew
```

### View Logs
```bash
sudo tail -f /var/log/tacticalrmm_ssl_renew.log
```

### Check Certificate Details
```bash
sudo openssl x509 -in /etc/letsencrypt/live/desk.nativeit.net/fullchain.pem -noout -dates -subject -issuer
```

## 📂 File Locations

```
Configuration:
  /root/.secrets/cloudflare.ini                - API credentials

Certificates:
  /etc/letsencrypt/live/desk.nativeit.net/
    ├── fullchain.pem                          - Full chain (use in nginx)
    ├── privkey.pem                            - Private key (use in nginx)
    ├── cert.pem                               - Certificate only
    └── chain.pem                              - Intermediate certs

Logs:
  /var/log/tacticalrmm_ssl_renew.log          - Script logs
  /var/log/letsencrypt/letsencrypt.log        - Certbot logs

Scripts:
  /home/native/dev/library/tacticalrmm/scripts/tacticalrmm/
    ├── auto_ssl_renew.sh                      - Main renewal script
    ├── setup_ssl_renewal.sh                   - Setup script
    ├── ssl_status.sh                          - Status checker
    ├── test_cloudflare_api.sh                 - API tester
    └── certbot_update.sh                      - Your original (kept for reference)
```

## ⏰ Automatic Renewal Schedule

**Default: Every Sunday at 3:00 AM**

```bash
# View cron job
sudo crontab -l | grep ssl

# Edit cron schedule
sudo crontab -e
```

The script will:
- Check if certificate expires within 30 days
- If yes: renew automatically
- If no: exit (no action needed)
- Either way: log the result

## 🔍 Monitoring

### What to Monitor

1. **Certificate expiration date**
   ```bash
   sudo ./ssl_status.sh
   ```

2. **Last renewal attempt**
   ```bash
   sudo tail -20 /var/log/tacticalrmm_ssl_renew.log
   ```

3. **Cron job is running**
   ```bash
   sudo crontab -l | grep ssl
   ```

### Recommended Schedule

- **Weekly**: Check `ssl_status.sh`
- **Monthly**: Review logs
- **Quarterly**: Verify cron is working

## 🚨 Troubleshooting

### Certificate Renewal Fails

1. **Test Cloudflare API**
   ```bash
   sudo ./test_cloudflare_api.sh
   ```

2. **Check logs**
   ```bash
   sudo tail -100 /var/log/tacticalrmm_ssl_renew.log
   ```

3. **Try dry-run**
   ```bash
   sudo ./auto_ssl_renew.sh --dry-run
   ```

### Common Issues

| Issue | Solution |
|-------|----------|
| Invalid API token | Regenerate at dash.cloudflare.com |
| Wrong permissions | Token needs Zone:DNS:Edit |
| Domain not found | Add desk.nativeit.net to Cloudflare |
| Rate limit hit | Wait (5 certs/week limit), use --dry-run |
| DNS propagation | Increase wait time in script |

## 🔐 Security

### What's Secure

✅ Credentials in `/root/.secrets/` (root only)  
✅ API token with minimal permissions  
✅ Token scoped to single zone  
✅ 600 file permissions  
✅ No credentials in logs  

### Best Practices

- Use API Token (not Global API Key)
- Rotate token annually
- Monitor access logs
- Keep scripts updated

## 📊 Comparison: Old vs New

### Before (Manual Process)
```bash
# Your old command:
sudo certbot certonly --manual -d *.desk.nativeit.net --agree-tos \
  --no-bootstrap --preferred-challenges dns -m sdavis@nativeit.net --no-eff-

# Problems:
❌ Manual TXT record creation required
❌ Have to watch for expiration
❌ No automation
❌ Error-prone
❌ Requires manual server reload
```

### After (Automated)
```bash
# One-time setup:
sudo ./setup_ssl_renewal.sh

# Then forget about it!
✅ Fully automated
✅ Automatic DNS management
✅ Smart renewal logic
✅ Web server auto-reload
✅ Comprehensive logging
✅ Runs automatically every week
```

## 🎯 What You Get

1. **Automated Renewal**
   - Certificate renewed automatically every ~60 days
   - No manual intervention needed
   - Guaranteed uptime

2. **Peace of Mind**
   - Never worry about expired certificates
   - Comprehensive error handling
   - Detailed logging for audit trail

3. **Professional Setup**
   - Production-ready configuration
   - Industry best practices
   - Secure credential storage

4. **Easy Monitoring**
   - Quick status checks
   - Clear logging
   - Simple troubleshooting

## 📚 Additional Resources

- [Certbot Documentation](https://eff-certbot.readthedocs.io/)
- [Cloudflare API Docs](https://developers.cloudflare.com/api/)
- [Let's Encrypt Rate Limits](https://letsencrypt.org/docs/rate-limits/)
- [DNS-01 Challenge Info](https://letsencrypt.org/docs/challenge-types/#dns-01-challenge)

## 🆘 Support

If you encounter issues:

1. Run diagnostics:
   ```bash
   sudo ./test_cloudflare_api.sh
   sudo ./ssl_status.sh
   sudo ./auto_ssl_renew.sh --dry-run
   ```

2. Check logs:
   ```bash
   sudo tail -100 /var/log/tacticalrmm_ssl_renew.log
   sudo tail -100 /var/log/letsencrypt/letsencrypt.log
   ```

3. Review documentation:
   - `README_SSL_RENEWAL.md` - Full documentation
   - `WORKFLOW.md` - Visual workflows and diagrams

## ✅ Verification Checklist

After setup, verify:

- [ ] Cloudflare API test passes
- [ ] Dry-run completes successfully
- [ ] Cron job is installed (`crontab -l`)
- [ ] Log file is created
- [ ] SSL status shows certificate info
- [ ] Certificate is valid for your domain

## 🎉 You're Done!

Your Tactical RMM instance now has **fully automated SSL certificate renewal**.

The system will:
- ✅ Check certificate weekly
- ✅ Renew when needed (< 30 days)
- ✅ Handle DNS challenges automatically
- ✅ Reload web server
- ✅ Log everything

**You can forget about SSL certificates!** 🚀

---

*Created for Tactical RMM instance at desk.nativeit.net*
*Uses Let's Encrypt + Cloudflare DNS-01 Challenge*
