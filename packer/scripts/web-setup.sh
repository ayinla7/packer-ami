#!/bin/bash
set -euo pipefail

ENVIRONMENT="${1:-development}"

echo "=== Starting web server setup for environment: ${ENVIRONMENT} ==="

# Install Nginx
echo "Installing Nginx..."
dnf install -y nginx

# Deploy the homepage
echo "Configuring Nginx homepage..."
# The index.html file is copied by Packer from the root directory
if [ -f /tmp/index.html ]; then
  echo "✓ Using custom index.html"
  cp /tmp/index.html /usr/share/nginx/html/index.html
else
  echo "⚠ Custom index.html not found, creating default homepage..."
  cat > /usr/share/nginx/html/index.html <<'HTML'
<!DOCTYPE html>
<html>
  <body style="font-family: sans-serif; text-align: center; padding: 50px;">
    <h1>Web Server</h1>
    <p>Environment: ${ENVIRONMENT}</p>
    <p>Served by Nginx on Amazon Linux 2023.</p>
  </body>
</html>
HTML
fi

chmod 644 /usr/share/nginx/html/index.html

# Enable and start Nginx
echo "Starting Nginx..."
systemctl enable nginx
systemctl start nginx

# Verify Nginx is running
if systemctl is-active --quiet nginx; then
  echo "✓ Nginx is running successfully"
else
  echo "✗ Failed to start Nginx"
  exit 1
fi

echo "=== Web server setup complete! ==="
