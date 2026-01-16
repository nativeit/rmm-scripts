#!/bin/bash

################################################################################
# Tactical RMM - Automated SSL Certificate Renewal Script
# Uses Let's Encrypt with Cloudflare DNS validation
# Domain: *.desk.nativeit.net
#
# Requirements:
#   - certbot with dns-cloudflare plugin
#   - Cloudflare API credentials
#   - nginx or apache web server (for certificate deployment)
#
# Usage:
#   ./auto_ssl_renew.sh [--force-renew] [--dry-run]
#
# Options:
#   --force-renew    Force renewal even if certificate is not expiring
#   --dry-run        Test the renewal process without making changes
################################################################################

set -e  # Exit on error

# Configuration
DOMAIN="*.desk.nativeit.net"
BASE_DOMAIN="desk.nativeit.net"
EMAIL="sdavis@nativeit.net"
CERT_NAME="desk.nativeit.net"
RENEW_DAYS_THRESHOLD=30  # Renew if certificate expires within this many days
LOG_FILE="/var/log/tacticalrmm_ssl_renew.log"
CLOUDFLARE_CREDENTIALS="/root/.secrets/cloudflare.ini"
CERT_PATH="/etc/letsencrypt/live/${CERT_NAME}"

# Tactical RMM specific paths (adjust as needed)
TRMM_NGINX_CONF="/etc/nginx/sites-available/rmm.conf"
TRMM_SERVICE="nginx"  # or "apache2" depending on your setup

# Parse command line arguments
FORCE_RENEW=false
DRY_RUN=false

while [[ $# -gt 0 ]]; do
    case $1 in
        --force-renew)
            FORCE_RENEW=true
            shift
            ;;
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        *)
            echo "Unknown option: $1"
            echo "Usage: $0 [--force-renew] [--dry-run]"
            exit 1
            ;;
    esac
done

# Logging function
log() {
    echo "[$(date '+%Y-%m-%d %H:%M:%S')] $1" | tee -a "$LOG_FILE"
}

# Error handling
error_exit() {
    log "ERROR: $1"
    exit 1
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   error_exit "This script must be run as root"
fi

log "=========================================="
log "Starting SSL Certificate Check/Renewal"
log "Domain: $DOMAIN"
log "Force Renew: $FORCE_RENEW"
log "Dry Run: $DRY_RUN"
log "=========================================="

# Check for required tools
command -v certbot >/dev/null 2>&1 || error_exit "certbot is not installed"
command -v curl >/dev/null 2>&1 || error_exit "curl is not installed"
command -v openssl >/dev/null 2>&1 || error_exit "openssl is not installed"

# Check if certbot cloudflare plugin is installed
if ! certbot plugins 2>/dev/null | grep -q "dns-cloudflare"; then
    log "Cloudflare DNS plugin not found. Installing..."
    if command -v apt-get >/dev/null 2>&1; then
        apt-get update && apt-get install -y python3-certbot-dns-cloudflare
    elif command -v yum >/dev/null 2>&1; then
        yum install -y python3-certbot-dns-cloudflare
    elif command -v pip3 >/dev/null 2>&1; then
        pip3 install certbot-dns-cloudflare
    else
        error_exit "Could not install certbot-dns-cloudflare plugin"
    fi
fi

# Check for Cloudflare credentials file
if [[ ! -f "$CLOUDFLARE_CREDENTIALS" ]]; then
    log "Cloudflare credentials file not found. Creating template..."
    mkdir -p "$(dirname "$CLOUDFLARE_CREDENTIALS")"
    cat > "$CLOUDFLARE_CREDENTIALS" << 'EOF'
# Cloudflare API credentials used by Certbot
# Choose ONE of the following methods:

# Method 1: Global API Key (legacy, not recommended)
# dns_cloudflare_email = your-cloudflare-email@example.com
# dns_cloudflare_api_key = your-global-api-key

# Method 2: API Token (recommended)
# Create a token with Zone:DNS:Edit permissions for your domain
dns_cloudflare_api_token = your-api-token-here
EOF
    chmod 600 "$CLOUDFLARE_CREDENTIALS"
    error_exit "Created template credentials file at $CLOUDFLARE_CREDENTIALS - Please edit with your Cloudflare API credentials"
fi

# Verify credentials file has proper permissions
chmod 600 "$CLOUDFLARE_CREDENTIALS"

# Check if credentials are configured
if grep -q "your-api-token-here\|your-global-api-key" "$CLOUDFLARE_CREDENTIALS"; then
    error_exit "Cloudflare credentials not configured in $CLOUDFLARE_CREDENTIALS"
fi

# Function to check certificate expiration
check_cert_expiration() {
    if [[ ! -f "${CERT_PATH}/fullchain.pem" ]]; then
        log "Certificate not found at ${CERT_PATH}/fullchain.pem"
        return 1
    fi
    
    local expiry_date=$(openssl x509 -enddate -noout -in "${CERT_PATH}/fullchain.pem" | cut -d= -f2)
    local expiry_epoch=$(date -d "$expiry_date" +%s)
    local current_epoch=$(date +%s)
    local days_until_expiry=$(( ($expiry_epoch - $current_epoch) / 86400 ))
    
    log "Current certificate expires in $days_until_expiry days (on $expiry_date)"
    
    if [[ $days_until_expiry -le $RENEW_DAYS_THRESHOLD ]]; then
        log "Certificate needs renewal (expires in $days_until_expiry days, threshold is $RENEW_DAYS_THRESHOLD days)"
        return 1
    else
        log "Certificate is still valid for $days_until_expiry days"
        return 0
    fi
}

# Check if renewal is needed
NEEDS_RENEWAL=false

if [[ "$FORCE_RENEW" == "true" ]]; then
    log "Force renewal requested"
    NEEDS_RENEWAL=true
elif ! check_cert_expiration; then
    NEEDS_RENEWAL=true
fi

if [[ "$NEEDS_RENEWAL" == "false" ]]; then
    log "No renewal needed. Certificate is valid."
    log "Use --force-renew to renew anyway."
    exit 0
fi

# Build certbot command
CERTBOT_CMD="certbot certonly"
CERTBOT_CMD+=" --dns-cloudflare"
CERTBOT_CMD+=" --dns-cloudflare-credentials $CLOUDFLARE_CREDENTIALS"
CERTBOT_CMD+=" --dns-cloudflare-propagation-seconds 60"
CERTBOT_CMD+=" -d $DOMAIN"
CERTBOT_CMD+=" -d $BASE_DOMAIN"  # Include base domain as well
CERTBOT_CMD+=" --email $EMAIL"
CERTBOT_CMD+=" --agree-tos"
CERTBOT_CMD+=" --non-interactive"
CERTBOT_CMD+=" --cert-name $CERT_NAME"

if [[ "$DRY_RUN" == "true" ]]; then
    CERTBOT_CMD+=" --dry-run"
fi

if [[ "$FORCE_RENEW" == "true" ]]; then
    CERTBOT_CMD+=" --force-renewal"
fi

# Run certbot
log "Running certbot command..."
log "Command: $CERTBOT_CMD"

if $CERTBOT_CMD 2>&1 | tee -a "$LOG_FILE"; then
    if [[ "$DRY_RUN" == "false" ]]; then
        log "Certificate obtained/renewed successfully!"
        
        # Verify the new certificate
        if [[ -f "${CERT_PATH}/fullchain.pem" ]]; then
            local new_expiry=$(openssl x509 -enddate -noout -in "${CERT_PATH}/fullchain.pem" | cut -d= -f2)
            log "New certificate expires on: $new_expiry"
            
            # Reload web server to use new certificate
            if systemctl is-active --quiet "$TRMM_SERVICE"; then
                log "Reloading $TRMM_SERVICE to apply new certificate..."
                if systemctl reload "$TRMM_SERVICE"; then
                    log "$TRMM_SERVICE reloaded successfully"
                else
                    log "WARNING: Failed to reload $TRMM_SERVICE"
                fi
            else
                log "WARNING: $TRMM_SERVICE is not running"
            fi
            
            # Optional: Test HTTPS connection
            log "Testing HTTPS connection to $BASE_DOMAIN..."
            if curl -sS --head --max-time 10 "https://${BASE_DOMAIN}" > /dev/null 2>&1; then
                log "HTTPS connection test successful"
            else
                log "WARNING: HTTPS connection test failed"
            fi
        fi
    else
        log "Dry run completed successfully - no changes made"
    fi
else
    error_exit "Certificate renewal failed!"
fi

log "=========================================="
log "SSL Certificate renewal process completed"
log "=========================================="

exit 0
