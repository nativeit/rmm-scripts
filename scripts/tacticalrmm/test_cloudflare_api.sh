#!/bin/bash

################################################################################
# Cloudflare API Token Tester
# Tests Cloudflare API credentials before attempting certificate renewal
################################################################################

CLOUDFLARE_CREDENTIALS="/root/.secrets/cloudflare.ini"
ZONE_NAME="desk.nativeit.net"

echo "=========================================="
echo "Cloudflare API Token Tester"
echo "=========================================="
echo ""

# Check if credentials file exists
if [[ ! -f "$CLOUDFLARE_CREDENTIALS" ]]; then
    echo "❌ Error: Credentials file not found at $CLOUDFLARE_CREDENTIALS"
    echo ""
    echo "Run setup_ssl_renewal.sh first to create the credentials file"
    exit 1
fi

# Parse credentials file
if grep -q "^dns_cloudflare_api_token" "$CLOUDFLARE_CREDENTIALS"; then
    AUTH_METHOD="token"
    API_TOKEN=$(grep "^dns_cloudflare_api_token" "$CLOUDFLARE_CREDENTIALS" | cut -d'=' -f2 | tr -d ' ')
    echo "📋 Using: API Token authentication (recommended)"
elif grep -q "^dns_cloudflare_api_key" "$CLOUDFLARE_CREDENTIALS"; then
    AUTH_METHOD="key"
    API_KEY=$(grep "^dns_cloudflare_api_key" "$CLOUDFLARE_CREDENTIALS" | cut -d'=' -f2 | tr -d ' ')
    API_EMAIL=$(grep "^dns_cloudflare_email" "$CLOUDFLARE_CREDENTIALS" | cut -d'=' -f2 | tr -d ' ')
    echo "📋 Using: Global API Key authentication (legacy)"
else
    echo "❌ Error: No valid credentials found in $CLOUDFLARE_CREDENTIALS"
    exit 1
fi

echo ""
echo "Testing Cloudflare API access..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Test 1: Verify API token/key works
echo "Test 1: Verify API credentials..."

if [[ "$AUTH_METHOD" == "token" ]]; then
    RESPONSE=$(curl -s -X GET "https://api.cloudflare.com/v4/user/tokens/verify" \
        -H "Authorization: Bearer $API_TOKEN" \
        -H "Content-Type: application/json")
else
    RESPONSE=$(curl -s -X GET "https://api.cloudflare.com/v4/user" \
        -H "X-Auth-Email: $API_EMAIL" \
        -H "X-Auth-Key: $API_KEY" \
        -H "Content-Type: application/json")
fi

if echo "$RESPONSE" | grep -q '"success":true'; then
    echo "  ✅ API credentials are valid"
    
    # Extract status if available
    if echo "$RESPONSE" | grep -q '"status":"active"'; then
        echo "  ✅ Token is active"
    fi
else
    echo "  ❌ API credentials are INVALID"
    echo ""
    echo "Response:"
    echo "$RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$RESPONSE"
    exit 1
fi

echo ""

# Test 2: Check zone access
echo "Test 2: Check access to zone '$ZONE_NAME'..."

if [[ "$AUTH_METHOD" == "token" ]]; then
    ZONES_RESPONSE=$(curl -s -X GET "https://api.cloudflare.com/v4/zones?name=$ZONE_NAME" \
        -H "Authorization: Bearer $API_TOKEN" \
        -H "Content-Type: application/json")
else
    ZONES_RESPONSE=$(curl -s -X GET "https://api.cloudflare.com/v4/zones?name=$ZONE_NAME" \
        -H "X-Auth-Email: $API_EMAIL" \
        -H "X-Auth-Key: $API_KEY" \
        -H "Content-Type: application/json")
fi

if echo "$ZONES_RESPONSE" | grep -q '"success":true'; then
    ZONE_ID=$(echo "$ZONES_RESPONSE" | grep -o '"id":"[^"]*"' | head -1 | cut -d'"' -f4)
    
    if [[ -n "$ZONE_ID" ]]; then
        echo "  ✅ Zone found: $ZONE_NAME"
        echo "  Zone ID: $ZONE_ID"
        
        # Get zone status
        ZONE_STATUS=$(echo "$ZONES_RESPONSE" | grep -o '"status":"[^"]*"' | head -1 | cut -d'"' -f4)
        if [[ "$ZONE_STATUS" == "active" ]]; then
            echo "  ✅ Zone is active"
        else
            echo "  ⚠️  Zone status: $ZONE_STATUS"
        fi
    else
        echo "  ❌ Zone '$ZONE_NAME' not found in your Cloudflare account"
        echo ""
        echo "Make sure:"
        echo "  1. The domain is added to your Cloudflare account"
        echo "  2. Nameservers are pointing to Cloudflare"
        echo "  3. If using API token, it has access to this zone"
        exit 1
    fi
else
    echo "  ❌ Failed to access zones"
    echo ""
    echo "Response:"
    echo "$ZONES_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$ZONES_RESPONSE"
    exit 1
fi

echo ""

# Test 3: Check DNS permissions
echo "Test 3: Check DNS edit permissions..."

if [[ "$AUTH_METHOD" == "token" ]]; then
    # Try to list DNS records (read permission)
    DNS_RESPONSE=$(curl -s -X GET "https://api.cloudflare.com/v4/zones/$ZONE_ID/dns_records?per_page=1" \
        -H "Authorization: Bearer $API_TOKEN" \
        -H "Content-Type: application/json")
else
    DNS_RESPONSE=$(curl -s -X GET "https://api.cloudflare.com/v4/zones/$ZONE_ID/dns_records?per_page=1" \
        -H "X-Auth-Email: $API_EMAIL" \
        -H "X-Auth-Key: $API_KEY" \
        -H "Content-Type: application/json")
fi

if echo "$DNS_RESPONSE" | grep -q '"success":true'; then
    echo "  ✅ DNS read permission: OK"
    
    # Note: We can't test write permission without creating a record,
    # so we just check if the endpoint is accessible
    echo "  ℹ️  DNS write permission: Not tested (will be used during renewal)"
else
    echo "  ❌ DNS read permission: FAILED"
    echo ""
    echo "If using API token, make sure it has Zone:DNS:Edit permissions"
    echo ""
    echo "Response:"
    echo "$DNS_RESPONSE" | python3 -m json.tool 2>/dev/null || echo "$DNS_RESPONSE"
    exit 1
fi

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ All tests passed!"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "Your Cloudflare API credentials are properly configured."
echo "You can now proceed with certificate renewal."
echo ""
echo "Next steps:"
echo "  - Test renewal:  sudo ./auto_ssl_renew.sh --dry-run"
echo "  - Force renewal: sudo ./auto_ssl_renew.sh --force-renew"
echo ""
echo "=========================================="

exit 0
