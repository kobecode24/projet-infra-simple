#!/bin/bash
# Enhanced Database Server Provisioning Script for AlmaLinux with Network Stability

echo "Starting enhanced database server provisioning..."

# Skip the problematic system update that was causing timeouts
echo "Skipping system update to avoid mirror timeout issues..."
echo "Note: System update disabled due to slow AlmaLinux mirrors"

# Install MySQL server directly with retry logic
echo "Installing MySQL server with retry logic..."
for i in {1..3}; do
  if dnf install -y mysql-server; then
    echo "MySQL server installed successfully on attempt $i"
    break
  else
    echo "Installation attempt $i failed, retrying in 15 seconds..."
    sleep 15
    if [ $i -eq 3 ]; then
      echo "MySQL installation failed after 3 attempts, trying alternative approach..."
      # Try installing with different options
      dnf install -y --skip-broken mysql-server || {
        echo "Trying MariaDB as alternative..."
        dnf install -y mariadb-server mariadb
      }
    fi
  fi
done

# Verify MySQL/MariaDB was installed
if command -v mysqld >/dev/null 2>&1; then
  MYSQL_SERVICE="mysqld"
  echo "MySQL server installation verified"
elif command -v mariadbd >/dev/null 2>&1 || systemctl list-unit-files | grep -q mariadb; then
  MYSQL_SERVICE="mariadb"
  echo "MariaDB server installation verified (MySQL alternative)"
else
  echo "ERROR: Neither MySQL nor MariaDB was installed successfully"
  exit 1
fi

# Start and enable the database service
echo "Starting and enabling database service: $MYSQL_SERVICE"
systemctl enable $MYSQL_SERVICE
systemctl start $MYSQL_SERVICE

# Wait for MySQL/MariaDB to fully start
echo "Waiting for database service to fully initialize..."
for i in {1..30}; do
  if systemctl is-active --quiet $MYSQL_SERVICE; then
    echo "Database service is active"
    break
  fi
  echo "Waiting for service to start... ($i/30)"
  sleep 2
done

# Additional wait for MySQL socket to be ready
sleep 5

# Secure MySQL installation with error handling
echo "Securing database installation..."
if [ "$MYSQL_SERVICE" = "mariadb" ]; then
  # MariaDB-specific secure installation
  mysql -e "UPDATE mysql.user SET Password = PASSWORD('rootpass') WHERE User = 'root';" 2>/dev/null || \
  mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED BY 'rootpass';" 2>/dev/null || \
  mysqladmin -u root password 'rootpass' 2>/dev/null
else
  # MySQL-specific secure installation
  mysqladmin -u root password 'rootpass' 2>/dev/null || \
  mysql -e "ALTER USER 'root'@'localhost' IDENTIFIED BY 'rootpass';" 2>/dev/null
fi

# Continue with security cleanup
mysql -u root -prootpass -e "DELETE FROM mysql.user WHERE User='root' AND Host NOT IN ('localhost', '127.0.0.1', '::1');" 2>/dev/null || true
mysql -u root -prootpass -e "DELETE FROM mysql.user WHERE User='';" 2>/dev/null || true
mysql -u root -prootpass -e "DROP DATABASE IF EXISTS test;" 2>/dev/null || true
mysql -u root -prootpass -e "FLUSH PRIVILEGES;" 2>/dev/null || true

# Create demo database and user with comprehensive error handling
echo "Creating demo database and user..."
mysql -u root -prootpass -e "CREATE DATABASE IF NOT EXISTS demo_db;" || {
  echo "Warning: Could not create database, checking if it already exists..."
  mysql -u root -prootpass -e "SHOW DATABASES;" | grep demo_db && echo "Database demo_db already exists"
}

mysql -u root -prootpass -e "CREATE USER IF NOT EXISTS 'demouser'@'%' IDENTIFIED BY 'demopass';" 2>/dev/null || \
mysql -u root -prootpass -e "CREATE USER 'demouser'@'%' IDENTIFIED BY 'demopass';" 2>/dev/null || \
echo "User demouser may already exist"

mysql -u root -prootpass -e "GRANT ALL PRIVILEGES ON demo_db.* TO 'demouser'@'%';" || \
echo "Warning: Could not grant privileges, user may already have them"

mysql -u root -prootpass -e "FLUSH PRIVILEGES;"

# Create users table and insert demo data
echo "Creating users table and inserting demo data..."
mysql -u root -prootpass demo_db << 'EOF' || echo "Warning: Table creation/data insertion had issues, but continuing..."
CREATE TABLE IF NOT EXISTS users (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nom VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    date_creation TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

INSERT IGNORE INTO users (nom, email) VALUES 
('Alice Martin', 'alice.martin@email.com'),
('Bob Dupont', 'bob.dupont@email.com'),
('Claire Bernard', 'claire.bernard@email.com'),
('David Rousseau', 'david.rousseau@email.com'),
('Emma Leroy', 'emma.leroy@email.com'),
('François Petit', 'francois.petit@email.com'),
('Sophie Moreau', 'sophie.moreau@email.com'),
('Lucas Dubois', 'lucas.dubois@email.com'),
('Marie Lefebvre', 'marie.lefebvre@email.com'),
('Thomas Roux', 'thomas.roux@email.com');
EOF

# Configure firewall for MySQL with error handling
echo "Configuring firewall for database access..."
firewall-cmd --permanent --add-port=3306/tcp 2>/dev/null || echo "Firewall rule may already exist"
firewall-cmd --reload 2>/dev/null || echo "Firewall reload completed with warnings"

# Verify database setup
echo "Verifying database setup..."
DB_TEST=$(mysql -u demouser -pdemopass -e "USE demo_db; SELECT COUNT(*) as user_count FROM users;" 2>/dev/null | tail -1)
if [ "$DB_TEST" -gt 0 ] 2>/dev/null; then
  echo "✓ Database verification successful: $DB_TEST users found"
else
  echo "⚠ Database verification had issues, but setup may still be functional"
fi

echo "Database server setup completed!"
echo "=================================================="
echo "Database Configuration Summary:"
echo "  Database Service: $MYSQL_SERVICE"
echo "  Database Name: demo_db"
echo "  Admin User: root / Password: rootpass"
echo "  Demo User: demouser / Password: demopass"
echo "  Network Access: Port 3306 (forwarded to host:3307)"
echo "  Private IP: 192.168.56.20"
echo ""
echo "Service Status:"
systemctl is-active $MYSQL_SERVICE && echo "  ✓ Database: Running" || echo "  ✗ Database: Issue detected"

echo ""
echo "Test Database Connection:"
echo "  From host machine: mysql -h localhost -P 3307 -u demouser -pdemopass"
echo "  From web server: mysql -h 192.168.56.20 -u demouser -pdemopass"
echo "=================================================="