#!/bin/bash
set -euo pipefail

AMI_ID="${1:-}"
REGION="${2:-eu-west-2}"
SEVERITY_THRESHOLD="${3:-MEDIUM}"

if [ -z "$AMI_ID" ]; then
  echo "❌ Usage: $0 <ami-id> [region] [severity-threshold]"
  echo "Severity: CRITICAL, HIGH, MEDIUM, LOW, INFORMATIONAL"
  exit 1
fi

echo "🔒 Security Scanning AMI: $AMI_ID"
echo "=================================================="
echo "Region: $REGION"
echo "Severity threshold: $SEVERITY_THRESHOLD"
echo ""

# Map severity to numbers for comparison
severity_to_num() {
  case "$1" in
    CRITICAL) echo 5 ;;
    HIGH) echo 4 ;;
    MEDIUM) echo 3 ;;
    LOW) echo 2 ;;
    INFORMATIONAL) echo 1 ;;
    *) echo 0 ;;
  esac
}

THRESHOLD_NUM=$(severity_to_num "$SEVERITY_THRESHOLD")

# Check for common security issues using AWS CLI
echo "Running security checks..."
echo ""

# 1. Check if AMI has public access
echo "1️⃣  Checking for public access..."
PUBLIC=$(aws ec2 describe-images \
  --image-ids "$AMI_ID" \
  --region "$REGION" \
  --query 'Images[0].Public' \
  --output text)

if [ "$PUBLIC" = "True" ]; then
  echo "  ⚠️  WARNING: AMI is public!"
else
  echo "  ✓ AMI is private"
fi

echo ""

# 2. Check EBS encryption
echo "2️⃣  Checking EBS encryption..."
ENCRYPTED=$(aws ec2 describe-images \
  --image-ids "$AMI_ID" \
  --region "$REGION" \
  --query 'Images[0].BlockDeviceMappings[0].Ebs.Encrypted' \
  --output text)

if [ "$ENCRYPTED" = "True" ]; then
  echo "  ✓ EBS is encrypted"
else
  echo "  ⚠️  WARNING: EBS is not encrypted!"
fi

echo ""

# 3. Check for outdated base AMI
echo "3️⃣  Checking AMI details..."
BASE_IMAGE=$(aws ec2 describe-images \
  --image-ids "$AMI_ID" \
  --region "$REGION" \
  --query 'Images[0].Name' \
  --output text)

CREATION_DATE=$(aws ec2 describe-images \
  --image-ids "$AMI_ID" \
  --region "$REGION" \
  --query 'Images[0].CreationDate' \
  --output text)

echo "  Name: $BASE_IMAGE"
echo "  Created: $CREATION_DATE"

# Check if AMI is older than 30 days
CREATION_EPOCH=$(date -d "$CREATION_DATE" +%s 2>/dev/null || date -j -f "%Y-%m-%dT%H:%M:%S.000Z" "$CREATION_DATE" +%s)
NOW_EPOCH=$(date +%s)
AGE_DAYS=$(( (NOW_EPOCH - CREATION_EPOCH) / 86400 ))

if [ $AGE_DAYS -gt 30 ]; then
  echo "  ⚠️  WARNING: AMI is $AGE_DAYS days old (consider rebuilding)"
else
  echo "  ✓ AMI is recent ($AGE_DAYS days old)"
fi

echo ""

# 4. Check tags for compliance
echo "4️⃣  Checking resource tags..."
TAGS=$(aws ec2 describe-images \
  --image-ids "$AMI_ID" \
  --region "$REGION" \
  --query 'Images[0].Tags' \
  --output json)

if echo "$TAGS" | jq -e '.[] | select(.Key=="Owner")' > /dev/null 2>&1; then
  echo "  ✓ Owner tag present"
else
  echo "  ⚠️  WARNING: Missing Owner tag"
fi

if echo "$TAGS" | jq -e '.[] | select(.Key=="Environment")' > /dev/null 2>&1; then
  echo "  ✓ Environment tag present"
else
  echo "  ⚠️  WARNING: Missing Environment tag"
fi

if echo "$TAGS" | jq -e '.[] | select(.Key=="BuildDate")' > /dev/null 2>&1; then
  echo "  ✓ BuildDate tag present"
else
  echo "  ⚠️  WARNING: Missing BuildDate tag"
fi

echo ""

# 5. Summary
echo "=================================================="
CRITICAL_FOUND=0
if [ "$PUBLIC" = "True" ]; then CRITICAL_FOUND=$((CRITICAL_FOUND + 1)); fi
if [ "$ENCRYPTED" != "True" ]; then CRITICAL_FOUND=$((CRITICAL_FOUND + 1)); fi

if [ $CRITICAL_FOUND -gt 0 ]; then
  echo "❌ SECURITY SCAN FAILED"
  echo "$CRITICAL_FOUND critical issue(s) found"
  exit 1
else
  echo "✅ SECURITY SCAN PASSED"
  echo "No critical security issues detected"
  exit 0
fi

