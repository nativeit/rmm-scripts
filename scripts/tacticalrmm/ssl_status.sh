#!/bin/bash

################################################################################
# Tactical RMM SSL Certificate - Quick Status Check
# Run this script to get a quick overview of your SSL certificate status
################################################################################

CERT_PATH="/etc/letsencrypt/live/desk.nativeit.net"
DOMAIN="desk.nativeit.net"

echo "=========================================="
echo "Tactical RMM SSL Certificate Status"
echo "=========================================="
echo ""

# Check if certificate exists
if [[ ! -f "${CERT_PATH}/fullchain.pem" ]]; then
    echo "❌ Certificate not found at ${CERT_PATH}/fullchain.pem"
    echo ""
    echo "To obtain a certificate, run:"
    echo "  sudo /path/to/auto_ssl_renew.sh --force-renew"
    exit 1
fi

# Get certificate information
echo "📋 Certificate Information:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

# Subject (domain)
SUBJECT=$(openssl x509 -in "${CERT_PATH}/fullchain.pem" -noout -subject | sed 's/subject=//')
echo "  Subject: $SUBJECT"

# Subject Alternative Names (SANs)
echo -n "  Domains: "
openssl x509 -in "${CERT_PATH}/fullchain.pem" -noout -text | grep -A1 "Subject Alternative Name" | tail -1 | sed 's/DNS://g' | sed 's/^[[:space:]]*//' || echo "$DOMAIN"

# Issuer
ISSUER=$(openssl x509 -in "${CERT_PATH}/fullchain.pem" -noout -issuer | sed 's/issuer=//' | sed 's/.*CN = //')
echo "  Issuer: $ISSUER"

# Valid from
VALID_FROM=$(openssl x509 -in "${CERT_PATH}/fullchain.pem" -noout -startdate | cut -d= -f2)
echo "  Valid From: $VALID_FROM"

# Valid until
VALID_UNTIL=$(openssl x509 -in "${CERT_PATH}/fullchain.pem" -noout -enddate | cut -d= -f2)
echo "  Valid Until: $VALID_UNTIL"

# Days until expiration
EXPIRY_EPOCH=$(date -d "$VALID_UNTIL" +%s 2>/dev/null || date -j -f "%b %d %T %Y %Z" "$VALID_UNTIL" +%s 2>/dev/null)
CURRENT_EPOCH=$(date +%s)
DAYS_LEFT=$(( ($EXPIRY_EPOCH - $CURRENT_EPOCH) / 86400 ))

echo ""
echo "📅 Expiration Status:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [[ $DAYS_LEFT -lt 0 ]]; then
    echo "  ❌ EXPIRED ${DAYS_LEFT#-} days ago!"
    echo "  Action Required: Renew immediately"
elif [[ $DAYS_LEFT -le 7 ]]; then
    echo "  ⚠️  CRITICAL: Expires in $DAYS_LEFT days!"
    echo "  Action Required: Renew immediately"
elif [[ $DAYS_LEFT -le 30 ]]; then
    echo "  ⚠️  WARNING: Expires in $DAYS_LEFT days"
    echo "  Action: Should renew soon"
elif [[ $DAYS_LEFT -le 60 ]]; then
    echo "  ✅ Valid for $DAYS_LEFT days"
    echo "  Status: Will auto-renew when under 30 days"
else
    echo "  ✅ Valid for $DAYS_LEFT days"
    echo "  Status: Healthy"
fi

# Check if auto-renewal is configured
echo ""
echo "⚙️  Auto-Renewal Configuration:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if crontab -l 2>/dev/null | grep -q "auto_ssl_renew.sh"; then
    echo "  ✅ Auto-renewal is ENABLED"
    echo "  Schedule:"
    crontab -l 2>/dev/null | grep "auto_ssl_renew.sh" | sed 's/^/    /'
else
    echo "  ⚠️  Auto-renewal not configured"
    echo "  Action: Run setup_ssl_renewal.sh"
fi

# Check recent renewal attempts
echo ""
echo "📜 Recent Activity:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [[ -f "/var/log/tacticalrmm_ssl_renew.log" ]]; then
    echo "  Last 5 log entries:"
    tail -5 /var/log/tacticalrmm_ssl_renew.log | sed 's/^/    /'
else
    echo "  No log file found at /var/log/tacticalrmm_ssl_renew.log"
fi

# Certificate files
echo ""
echo "📁 Certificate Files:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
for file in fullchain.pem privkey.pem cert.pem chain.pem; do
    if [[ -f "${CERT_PATH}/${file}" ]]; then
        SIZE=$(ls -lh "${CERT_PATH}/${file}" | awk '{print $5}')
        MODIFIED=$(ls -l "${CERT_PATH}/${file}" | awk '{print $6, $7, $8}')
        echo "  ✅ ${file}: ${SIZE} (modified: ${MODIFIED})"
    else
        echo "  ❌ ${file}: NOT FOUND"
    fi
done

# Quick commands
echo ""
echo "🔧 Quick Commands:"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "  Test renewal:    sudo auto_ssl_renew.sh --dry-run"
echo "  Force renewal:   sudo auto_ssl_renew.sh --force-renew"
echo "  View logs:       sudo tail -f /var/log/tacticalrmm_ssl_renew.log"
echo "  Edit cron:       sudo crontab -e"
echo ""
echo "=========================================="

exit 0
