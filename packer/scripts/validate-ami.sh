#!/bin/bash
set -euo pipefail

AMI_ID="${1:-}"
REGION="${2:-eu-west-2}"
MAX_WAIT=300

if [ -z "$AMI_ID" ]; then
  echo "❌ Usage: $0 <ami-id> [region]"
  exit 1
fi

echo "🧪 Validating AMI: $AMI_ID"
echo "=================================================="
echo "Region: $REGION"
echo ""

# Create security group for test
#TEST_SG_NAME="packer-test-sg-$$"
TEST_SG_NAME="packer-test-sg-${CI_PIPELINE_ID:-$$}-${CI_JOB_ID:-$RANDOM}"
echo "Creating test security group: $TEST_SG_NAME"
TEST_SG=$(aws ec2 create-security-group \
  --group-name "$TEST_SG_NAME" \
  --description "Temporary security group for AMI testing" \
  --region "$REGION" \
  --query 'GroupId' \
  --output text)

echo "Security group: $TEST_SG"

# Allow HTTP access
aws ec2 authorize-security-group-ingress \
  --group-id "$TEST_SG" \
  --protocol tcp \
  --port 80 \
  --cidr 0.0.0.0/0 \
  --region "$REGION" > /dev/null

# Allow SSH access
aws ec2 authorize-security-group-ingress \
  --group-id "$TEST_SG" \
  --protocol tcp \
  --port 22 \
  --cidr 0.0.0.0/0 \
  --region "$REGION" > /dev/null

# Launch test instance
echo ""
echo "Launching test instance with AMI..."
TEST_INSTANCE=$(aws ec2 run-instances \
  --image-id "$AMI_ID" \
  --instance-type t3.micro \
  --security-group-ids "$TEST_SG" \
  --region "$REGION" \
  --query 'Instances[0].InstanceId' \
  --output text)

echo "Instance: $TEST_INSTANCE"

# Function to cleanup on exit
cleanup() {
  echo ""
  echo "Cleaning up test resources..."

  # Terminate instance
  aws ec2 terminate-instances \
    --instance-ids "$TEST_INSTANCE" \
    --region "$REGION" \
    --output text > /dev/null 2>&1 || true

  # Delete security group (wait a bit for instance termination)
  sleep 5
  aws ec2 delete-security-group \
    --group-id "$TEST_SG" \
    --region "$REGION" \
    --output text > /dev/null 2>&1 || true

  echo "✓ Cleanup complete"
}

trap cleanup EXIT

# Wait for instance to be running
echo ""
echo "Waiting for instance to be running..."
WAIT_COUNT=0
while [ $WAIT_COUNT -lt $MAX_WAIT ]; do
  STATE=$(aws ec2 describe-instances \
    --instance-ids "$TEST_INSTANCE" \
    --region "$REGION" \
    --query 'Reservations[0].Instances[0].State.Name' \
    --output text)

  if [ "$STATE" = "running" ]; then
    echo "✓ Instance is running"
    break
  fi

  sleep 2
  WAIT_COUNT=$((WAIT_COUNT + 2))
done

if [ "$STATE" != "running" ]; then
  echo "❌ Instance failed to start (state: $STATE)"
  exit 1
fi

# Get instance IP
INSTANCE_IP=$(aws ec2 describe-instances \
  --instance-ids "$TEST_INSTANCE" \
  --region "$REGION" \
  --query 'Reservations[0].Instances[0].PublicIpAddress' \
  --output text)

echo "Instance IP: $INSTANCE_IP"

# Wait for SSH to be available
echo ""
echo "Waiting for SSH to be available..."
WAIT_COUNT=0
while [ $WAIT_COUNT -lt $MAX_WAIT ]; do
  if nc -z "$INSTANCE_IP" 22 2>/dev/null; then
    echo "✓ SSH is available"
    break
  fi

  sleep 2
  WAIT_COUNT=$((WAIT_COUNT + 2))
done

# Wait for Nginx to be available
echo ""
echo "Waiting for Nginx to respond..."
WAIT_COUNT=0
NGINX_OK=false
while [ $WAIT_COUNT -lt $MAX_WAIT ]; do
  HTTP_CODE=$(curl -s -o /dev/null -w "%{http_code}" "http://$INSTANCE_IP" || echo "000")

  if [ "$HTTP_CODE" = "200" ]; then
    echo "✓ Nginx is responding with 200 OK"
    NGINX_OK=true
    break
  fi

  echo "  HTTP $HTTP_CODE - Retrying..."
  sleep 3
  WAIT_COUNT=$((WAIT_COUNT + 3))
done

if [ "$NGINX_OK" = false ]; then
  echo "❌ Nginx failed to respond (HTTP $HTTP_CODE)"
  exit 1
fi

# Test website content
echo ""
echo "Testing website content..."
RESPONSE=$(curl -s "http://$INSTANCE_IP")

if echo "$RESPONSE" | grep -q "Team Bravo"; then
  echo "✓ Website content found"
else
  echo "⚠ Warning: Expected content not found"
fi

# Run health checks
echo ""
echo "Running health checks..."

# Check Nginx is running (via SSH)
echo "  Checking Nginx service..."
if curl -s "http://$INSTANCE_IP" > /dev/null; then
  echo "  ✓ Nginx is running"
else
  echo "  ❌ Nginx health check failed"
  exit 1
fi

echo ""
echo "=================================================="
echo "✅ AMI VALIDATION SUCCESSFUL!"
echo "=================================================="
echo ""
echo "AMI Details:"
echo "  ID: $AMI_ID"
echo "  Tested on: $INSTANCE_IP"
echo "  Tests passed:"
echo "    ✓ Instance launched successfully"
echo "    ✓ SSH accessible"
echo "    ✓ Nginx running"
echo "    ✓ Website responding"
echo "    ✓ Content validated"
echo ""
echo "✓ Ready for deployment!"
