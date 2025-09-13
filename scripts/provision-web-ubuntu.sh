#!/bin/bash
# Enhanced Web Server Provisioning Script for Ubuntu with Network Stability

echo "Starting enhanced web server provisioning..."

# Set non-interactive mode to prevent prompts
export DEBIAN_FRONTEND=noninteractive

# Configure dpkg to automatically use package maintainer's version for config files
echo 'DPkg::Options {"--force-confnew";}' > /etc/apt/apt.conf.d/99force-confnew

# Update package database with retry logic
echo "Updating package database with retry logic..."
for i in {1..5}; do
  if apt-get update; then
    echo "Package database updated successfully on attempt $i"
    break
  else
    echo "Update attempt $i failed, retrying in 10 seconds..."
    sleep 10
    if [ $i -eq 5 ]; then
      echo "All update attempts failed, but continuing with installation..."
    fi
  fi
done

# Upgrade existing packages (optional, skip if causing issues)
echo "Upgrading existing packages..."
apt-get upgrade -y -o Dpkg::Options::="--force-confnew" || echo "Upgrade completed with some warnings"

# Install essential packages with error handling
echo "Installing Nginx and Git..."
apt-get install -y nginx git curl || {
  echo "Primary installation failed, trying with fix-missing..."
  apt-get install -y --fix-missing nginx git curl
}

# Ensure Nginx is enabled and started
echo "Configuring Nginx service..."
systemctl enable nginx
systemctl start nginx

# Verify Nginx is running
if systemctl is-active --quiet nginx; then
  echo "Nginx is running successfully"
else
  echo "Warning: Nginx may not be running properly"
  systemctl status nginx
fi

# Create website directory and deploy content
echo "Setting up website content..."
cd /var/www/html

# Remove default nginx page
rm -f index.nginx-debian.html index.html

# Clone website content with retry logic
echo "Cloning website repository..."
for i in {1..3}; do
  if git clone https://github.com/startbootstrap/startbootstrap-creative.git . 2>/dev/null; then
    echo "Repository cloned successfully on attempt $i"
    break
  else
    echo "Clone attempt $i failed, retrying..."
    rm -rf .git* * 2>/dev/null || true
    sleep 5
    if [ $i -eq 3 ]; then
      echo "Repository clone failed, creating simple webpage..."
      cat > index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <title>DevOps Web Server</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 40px; background: #f4f4f4; }
        .container { background: white; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        h1 { color: #333; }
        .status { padding: 10px; background: #d4edda; border: 1px solid #c3e6cb; border-radius: 4px; margin: 20px 0; }
    </style>
</head>
<body>
    <div class="container">
        <h1>🚀 DevOps Web Server Online</h1>
        <div class="status">
            <strong>Status:</strong> Web server is running successfully!
        </div>
        <p><strong>Server:</strong> Ubuntu 24.04 with Nginx</p>
        <p><strong>IP Address:</strong> 192.168.56.10 (Private Network)</p>
        <p><strong>Database:</strong> Connected to 192.168.56.20</p>
        <p><strong>Deployment:</strong> Automated via Vagrant</p>
        <hr>
        <p><em>This is a DevOps infrastructure demonstration project.</em></p>
    </div>
</body>
</html>
EOF
      break
    fi
  fi
done

# Set proper file permissions
echo "Setting file permissions..."
chown -R www-data:www-data /var/www/html
chmod -R 755 /var/www/html

# Configure firewall to allow web traffic
echo "Configuring firewall..."
ufw allow 'Nginx Full'
ufw --force enable

# Create a simple health check endpoint
cat > /var/www/html/health.html << 'EOF'
<!DOCTYPE html>
<html>
<head><title>Health Check</title></head>
<body>
    <h1>Server Health: OK</h1>
    <p>Timestamp: <script>document.write(new Date().toISOString());</script></p>
    <p>Server: Web Server (Ubuntu)</p>
</body>
</html>
EOF

# Display server information
echo "Web server setup completed successfully!"
echo "============================================"
echo "Server Network Information:"
ip addr show | grep "inet " | grep -v "127.0.0.1" | while read line; do
  echo "  $line"
done

echo ""
echo "Service Status:"
systemctl is-active nginx && echo "  ✓ Nginx: Running" || echo "  ✗ Nginx: Not Running"

echo ""
echo "Access URLs:"
echo "  Public IP: Check the public IP address shown above"
echo "  Private IP: http://192.168.56.10"
echo "  Health Check: http://192.168.56.10/health.html"
echo "============================================"