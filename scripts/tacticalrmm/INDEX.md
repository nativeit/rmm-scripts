# Tactical RMM - SSL Renewal Scripts Index

## 📁 Files in This Directory

### 🔧 Executable Scripts

1. **`setup_ssl_renewal.sh`** - START HERE!
   - One-time setup script
   - Installs dependencies
   - Configures Cloudflare credentials
   - Tests configuration
   - Sets up cron job
   - **Run this first!**

2. **`auto_ssl_renew.sh`** - Main renewal script
   - Automatic certificate renewal
   - Checks expiration status
   - Uses Cloudflare DNS-01 challenge
   - Reloads web server
   - Called by cron automatically
   - Can be run manually for testing

3. **`ssl_status.sh`** - Status checker
   - Quick certificate status
   - Expiration information
   - Auto-renewal configuration
   - Recent activity logs
   - Use anytime to check status

4. **`test_cloudflare_api.sh`** - API credentials tester
   - Validates Cloudflare API token
   - Checks zone access
   - Verifies DNS permissions
   - Useful for troubleshooting

5. **`certbot_update.sh`** - Original manual command
   - Your original manual certbot command
   - Kept for reference
   - No longer needed (automated now!)

### 📚 Documentation

6. **`SUMMARY.md`** - Quick overview (READ THIS FIRST!)
   - Complete solution summary
   - Quick start guide
   - Common commands
   - Troubleshooting quick reference

7. **`README_SSL_RENEWAL.md`** - Complete documentation
   - Detailed installation guide
   - Full usage instructions
   - Comprehensive troubleshooting
   - Security considerations
   - All technical details

8. **`WORKFLOW.md`** - Visual workflows
   - Setup process diagrams
   - Renewal flow charts
   - DNS-01 challenge explanation
   - Decision trees
   - File structure

9. **`INDEX.md`** - This file
   - Directory overview
   - File descriptions
   - Quick reference

## 🚀 Quick Start Guide

### For First-Time Setup:

```bash
# 1. Navigate to directory
cd /home/native/dev/library/tacticalrmm/scripts/tacticalrmm

# 2. Read the summary
cat SUMMARY.md

# 3. Make scripts executable
chmod +x *.sh

# 4. Run setup
sudo ./setup_ssl_renewal.sh

# 5. Follow the prompts to configure Cloudflare API credentials
```

### For Daily Use:

```bash
# Check certificate status
sudo ./ssl_status.sh

# Test Cloudflare API
sudo ./test_cloudflare_api.sh

# Test renewal process (no changes)
sudo ./auto_ssl_renew.sh --dry-run

# Force renewal
sudo ./auto_ssl_renew.sh --force-renew

# View logs
sudo tail -f /var/log/tacticalrmm_ssl_renew.log
```

## 📖 Documentation Reading Order

1. **Start here**: `SUMMARY.md` - Get the big picture
2. **Setup**: `README_SSL_RENEWAL.md` - Installation section
3. **Understand**: `WORKFLOW.md` - How it works
4. **Reference**: `README_SSL_RENEWAL.md` - Troubleshooting section

## 🎯 Use Cases

### "I just want to get started"
→ Run: `sudo ./setup_ssl_renewal.sh`
→ Read: `SUMMARY.md`

### "I want to understand how it works"
→ Read: `WORKFLOW.md`
→ Read: `README_SSL_RENEWAL.md`

### "Something isn't working"
→ Run: `sudo ./test_cloudflare_api.sh`
→ Run: `sudo ./ssl_status.sh`
→ Read: `README_SSL_RENEWAL.md` - Troubleshooting section

### "I want to check my certificate"
→ Run: `sudo ./ssl_status.sh`

### "I need to renew now"
→ Run: `sudo ./auto_ssl_renew.sh --force-renew`

### "I want to test without making changes"
→ Run: `sudo ./auto_ssl_renew.sh --dry-run`

## 🗂️ File Dependencies

```
setup_ssl_renewal.sh
  ├─ Creates: /root/.secrets/cloudflare.ini
  ├─ Installs: certbot, python3-certbot-dns-cloudflare
  ├─ Calls: auto_ssl_renew.sh (for testing)
  └─ Creates: cron job

auto_ssl_renew.sh
  ├─ Requires: /root/.secrets/cloudflare.ini
  ├─ Uses: certbot with dns-cloudflare plugin
  ├─ Creates: /var/log/tacticalrmm_ssl_renew.log
  └─ Manages: /etc/letsencrypt/live/desk.nativeit.net/

ssl_status.sh
  ├─ Reads: /etc/letsencrypt/live/desk.nativeit.net/fullchain.pem
  ├─ Reads: /var/log/tacticalrmm_ssl_renew.log
  └─ Reads: crontab

test_cloudflare_api.sh
  ├─ Reads: /root/.secrets/cloudflare.ini
  └─ Tests: Cloudflare API connectivity
```

## 🔐 Security Files

**Protected files** (only root can read):
- `/root/.secrets/cloudflare.ini` (600 permissions)
- `/etc/letsencrypt/` (certificates)

**Script files** (executable):
- All `*.sh` files in this directory (755 permissions)

**Log files**:
- `/var/log/tacticalrmm_ssl_renew.log`
- `/var/log/letsencrypt/letsencrypt.log`

## 📊 File Sizes Reference

| File | Approx. Size | Type |
|------|--------------|------|
| setup_ssl_renewal.sh | 6 KB | Script |
| auto_ssl_renew.sh | 8 KB | Script |
| ssl_status.sh | 4 KB | Script |
| test_cloudflare_api.sh | 6 KB | Script |
| README_SSL_RENEWAL.md | 9 KB | Docs |
| WORKFLOW.md | 11 KB | Docs |
| SUMMARY.md | 9 KB | Docs |
| INDEX.md | 5 KB | Docs |

## 🎓 Learning Path

### Beginner
1. Read `SUMMARY.md`
2. Run `setup_ssl_renewal.sh`
3. Run `ssl_status.sh` to verify

### Intermediate
1. Read `README_SSL_RENEWAL.md`
2. Understand Cloudflare API setup
3. Run test commands

### Advanced
1. Read `WORKFLOW.md` - understand DNS-01 challenge
2. Review `auto_ssl_renew.sh` source code
3. Customize renewal parameters
4. Adjust cron schedule

## 📞 Getting Help

**Check status first:**
```bash
sudo ./ssl_status.sh
sudo ./test_cloudflare_api.sh
```

**Review logs:**
```bash
sudo tail -100 /var/log/tacticalrmm_ssl_renew.log
```

**Consult documentation:**
- Troubleshooting: `README_SSL_RENEWAL.md`
- Workflows: `WORKFLOW.md`
- Overview: `SUMMARY.md`

## ✅ Success Indicators

After setup, you should see:
- ✅ All API tests pass (`test_cloudflare_api.sh`)
- ✅ Dry-run succeeds (`auto_ssl_renew.sh --dry-run`)
- ✅ Cron job installed (`crontab -l`)
- ✅ Status shows cert info (`ssl_status.sh`)

## 🎯 What Each File Does (One-Liner)

| File | Purpose |
|------|---------|
| `setup_ssl_renewal.sh` | Initial setup wizard |
| `auto_ssl_renew.sh` | Does the actual renewal |
| `ssl_status.sh` | Shows current status |
| `test_cloudflare_api.sh` | Tests API credentials |
| `SUMMARY.md` | Quick overview guide |
| `README_SSL_RENEWAL.md` | Complete manual |
| `WORKFLOW.md` | Visual diagrams |
| `INDEX.md` | This navigation guide |

## 🔄 Typical Workflow

```
Day 1:
  └─ Run setup_ssl_renewal.sh
     └─ Configure Cloudflare
        └─ Setup completes ✅

Week 1-8:
  └─ Cron runs weekly
     └─ Certificate still valid
        └─ No action taken

Week 9:
  └─ Cron runs
     └─ Certificate < 30 days
        └─ Automatic renewal ✅
           └─ New cert issued
              └─ Web server reloaded

Repeat forever! 🔄
```

## 📝 Notes

- All times in cron are in server's local timezone
- Default renewal: Every Sunday at 3:00 AM
- Certificate renews when < 30 days until expiration
- Let's Encrypt certificates valid for 90 days
- Renewal happens around day 60 (30 days before expiry)

## 🌟 Best Practices

1. **After setup**: Run `ssl_status.sh` weekly for first month
2. **Monitor logs**: Check logs after first automatic renewal
3. **Test regularly**: Run `--dry-run` quarterly to ensure it works
4. **Keep backups**: Keep Cloudflare API token in password manager
5. **Security**: Rotate API token annually

## 🚀 You're Ready!

Everything you need is in this directory:
- ✅ Automated renewal script
- ✅ Setup wizard
- ✅ Status checkers
- ✅ Complete documentation
- ✅ Troubleshooting guides

**Next step**: Run `sudo ./setup_ssl_renewal.sh`

---

*Part of Tactical RMM SSL Certificate Management*
*Domain: *.desk.nativeit.net*
*Method: Let's Encrypt + Cloudflare DNS-01*
