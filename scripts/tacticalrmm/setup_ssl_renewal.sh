#!/bin/bash

################################################################################
# Tactical RMM - SSL Renewal Setup Script
# Sets up automated SSL certificate renewal with Cloudflare DNS validation
#
# This script:
#   1. Installs certbot and cloudflare plugin
#   2. Creates cloudflare credentials file
#   3. Tests the renewal process
#   4. Sets up a cron job for automatic renewals
################################################################################

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
RENEWAL_SCRIPT="${SCRIPT_DIR}/auto_ssl_renew.sh"
CLOUDFLARE_CREDENTIALS="/root/.secrets/cloudflare.ini"
CRON_SCHEDULE="0 3 * * 0"  # Run every Sunday at 3 AM

echo "=========================================="
echo "Tactical RMM SSL Renewal Setup"
echo "=========================================="

# Check if running as root
if [[ $EUID -ne 0 ]]; then
   echo "ERROR: This script must be run as root"
   exit 1
fi

# Detect package manager
if command -v apt-get >/dev/null 2>&1; then
    PKG_MANAGER="apt"
elif command -v yum >/dev/null 2>&1; then
    PKG_MANAGER="yum"
else
    echo "ERROR: Unsupported package manager"
    exit 1
fi

# Install certbot and cloudflare plugin
echo ""
echo "Step 1: Installing certbot and cloudflare plugin..."
if [[ "$PKG_MANAGER" == "apt" ]]; then
    apt-get update
    apt-get install -y certbot python3-certbot-dns-cloudflare curl openssl
elif [[ "$PKG_MANAGER" == "yum" ]]; then
    yum install -y certbot python3-certbot-dns-cloudflare curl openssl
fi

echo "✓ Certbot installed successfully"

# Create credentials directory
echo ""
echo "Step 2: Setting up Cloudflare credentials..."
mkdir -p "$(dirname "$CLOUDFLARE_CREDENTIALS")"

# Check if credentials file already exists
if [[ -f "$CLOUDFLARE_CREDENTIALS" ]] && ! grep -q "your-api-token-here\|your-global-api-key" "$CLOUDFLARE_CREDENTIALS"; then
    echo "✓ Cloudflare credentials file already exists and appears configured"
else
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
    
    echo ""
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo "IMPORTANT: Configure Cloudflare API credentials"
    echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    echo ""
    echo "To get your Cloudflare API Token (recommended method):"
    echo "  1. Log in to https://dash.cloudflare.com"
    echo "  2. Go to: My Profile → API Tokens"
    echo "  3. Click 'Create Token'"
    echo "  4. Use the 'Edit zone DNS' template"
    echo "  5. Under Zone Resources, select your domain: desk.nativeit.net"
    echo "  6. Click 'Continue to summary' → 'Create Token'"
    echo "  7. Copy the token and paste it in the credentials file"
    echo ""
    echo "Edit the file: $CLOUDFLARE_CREDENTIALS"
    echo ""
    read -p "Press Enter after you've configured the credentials file..."
    
    # Open editor if available
    if command -v nano >/dev/null 2>&1; then
        nano "$CLOUDFLARE_CREDENTIALS"
    elif command -v vi >/dev/null 2>&1; then
        vi "$CLOUDFLARE_CREDENTIALS"
    else
        echo "Please edit $CLOUDFLARE_CREDENTIALS manually"
    fi
    
    # Verify configuration
    if grep -q "your-api-token-here\|your-global-api-key" "$CLOUDFLARE_CREDENTIALS"; then
        echo ""
        echo "ERROR: Cloudflare credentials still contain placeholder values"
        echo "Please edit $CLOUDFLARE_CREDENTIALS and add your actual credentials"
        exit 1
    fi
fi

chmod 600 "$CLOUDFLARE_CREDENTIALS"
echo "✓ Cloudflare credentials configured"

# Make renewal script executable
echo ""
echo "Step 3: Setting up renewal script..."
chmod +x "$RENEWAL_SCRIPT"
echo "✓ Renewal script is executable: $RENEWAL_SCRIPT"

# Test the renewal process
echo ""
echo "Step 4: Testing SSL renewal process (dry run)..."
echo "This will verify your Cloudflare credentials and DNS configuration"
echo "without actually obtaining a certificate..."
echo ""

if "$RENEWAL_SCRIPT" --dry-run; then
    echo ""
    echo "✓ Dry run completed successfully!"
else
    echo ""
    echo "✗ Dry run failed. Please check the log at /var/log/tacticalrmm_ssl_renew.log"
    echo ""
    echo "Common issues:"
    echo "  - Incorrect Cloudflare API token"
    echo "  - API token doesn't have permissions for desk.nativeit.net domain"
    echo "  - DNS zone for desk.nativeit.net not managed by Cloudflare"
    exit 1
fi

# Set up cron job
echo ""
echo "Step 5: Setting up automatic renewal cron job..."
CRON_CMD="$RENEWAL_SCRIPT >> /var/log/tacticalrmm_ssl_renew.log 2>&1"
CRON_ENTRY="$CRON_SCHEDULE $CRON_CMD"

# Remove existing cron job if present
crontab -l 2>/dev/null | grep -v "$RENEWAL_SCRIPT" | crontab - || true

# Add new cron job
(crontab -l 2>/dev/null; echo "$CRON_ENTRY") | crontab -

echo "✓ Cron job installed: $CRON_SCHEDULE (Every Sunday at 3 AM)"

# Show current crontab
echo ""
echo "Current cron jobs:"
crontab -l | grep "$RENEWAL_SCRIPT" || echo "  (none found)"

# Summary
echo ""
echo "=========================================="
echo "✓ Setup Complete!"
echo "=========================================="
echo ""
echo "Summary:"
echo "  - Certbot with Cloudflare DNS plugin: Installed"
echo "  - Cloudflare credentials: Configured at $CLOUDFLARE_CREDENTIALS"
echo "  - Renewal script: $RENEWAL_SCRIPT"
echo "  - Automatic renewal: Enabled (runs $CRON_SCHEDULE)"
echo "  - Log file: /var/log/tacticalrmm_ssl_renew.log"
echo ""
echo "Manual commands:"
echo "  - Test renewal:       $RENEWAL_SCRIPT --dry-run"
echo "  - Force renewal:      $RENEWAL_SCRIPT --force-renew"
echo "  - Check certificate:  openssl x509 -in /etc/letsencrypt/live/desk.nativeit.net/fullchain.pem -noout -dates"
echo ""
echo "Next steps:"
echo "  1. Review the cron schedule if needed (edit with: crontab -e)"
echo "  2. Monitor the first automatic renewal in the log file"
echo "  3. Consider running a test renewal: $RENEWAL_SCRIPT --force-renew"
echo ""
echo "=========================================="

exit 0
