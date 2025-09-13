Vagrant.configure("2") do |config|
  
  # Web Server Configuration
  config.vm.define "web-server" do |web|
    web.vm.box = "bento/ubuntu-24.04"
    web.vm.hostname = "web-server"
    
    # Network configuration
    web.vm.network "public_network", bridge: "Realtek 8822CE Wireless LAN 802.11ac PCI-E NIC"
    web.vm.network "private_network", ip: "192.168.56.10"
    
    # Resource allocation with DNS fixes
    web.vm.provider "virtualbox" do |vb|
      vb.memory = "1024"
      vb.cpus = 1
      vb.name = "DevOps-Web-Server"
      
      # CRITICAL DNS FIXES - These resolve repository connectivity issues
      # Force VirtualBox to use Windows host DNS instead of internal proxy
      vb.customize ["modifyvm", :id, "--natdnshostresolver1", "on"]
      vb.customize ["modifyvm", :id, "--natdnsproxy1", "on"]
      
      # Ensure network adapter is properly configured
      vb.customize ["modifyvm", :id, "--cableconnected1", "on"]
    end
    
    # Folder synchronization
    web.vm.synced_folder "./website", "/var/www/html", create: true
    
    # Network stability provisioning - run this first
    web.vm.provision "shell", name: "network-setup", inline: <<-SHELL
      echo "=== Configuring Network Stability for Web Server ==="
      
      # Force IPv4 to avoid IPv6 connectivity issues
      echo 'Acquire::ForceIPv4 "true";' > /etc/apt/apt.conf.d/99force-ipv4
      
      # Configure robust APT settings with longer timeouts and retries
      cat > /etc/apt/apt.conf.d/99robust << 'EOF'
Acquire::Retries "10";
Acquire::http::Timeout "300";
Acquire::https::Timeout "300";
Acquire::ftp::Timeout "300";
EOF
      
      # Wait for DNS resolution to stabilize
      echo "Waiting for DNS resolution to stabilize..."
      for i in {1..30}; do
        if nslookup archive.ubuntu.com > /dev/null 2>&1; then
          echo "DNS resolution working!"
          break
        fi
        echo "Attempt $i: Waiting for DNS..."
        sleep 2
      done
      
      # Test repository connectivity
      echo "Testing repository connectivity..."
      if ! curl -I --connect-timeout 10 http://archive.ubuntu.com/ubuntu/ > /dev/null 2>&1; then
        echo "Primary repository unreachable, configuring alternative mirror..."
        sed -i 's|http://archive.ubuntu.com/ubuntu|http://mirrors.cloudflare.com/ubuntu|g' /etc/apt/sources.list.d/ubuntu.sources 2>/dev/null || true
      fi
      
      echo "Network configuration completed for web server"
    SHELL
    
    # Web server provisioning
    web.vm.provision "shell", path: "scripts/provision-web-ubuntu.sh"
  end

  # Database Server Configuration
  config.vm.define "db-server" do |db|
    db.vm.box = "almalinux/8"
    db.vm.hostname = "db-server"
    
    # Private network only
    db.vm.network "private_network", ip: "192.168.56.20"
    
    # Port forwarding for database access
    db.vm.network "forwarded_port", guest: 3306, host: 3307
    
    # Resource allocation with enhanced DNS fixes
    db.vm.provider "virtualbox" do |vb|
      vb.memory = "1024"
      vb.cpus = 1
      vb.name = "DevOps-DB-Server"
      
      # Enhanced DNS fixes for AlmaLinux - these are crucial for reliable networking
      vb.customize ["modifyvm", :id, "--natdnshostresolver1", "on"]
      vb.customize ["modifyvm", :id, "--natdnsproxy1", "on"]
      vb.customize ["modifyvm", :id, "--cableconnected1", "on"]
      # Use Intel adapter for better compatibility with AlmaLinux
      vb.customize ["modifyvm", :id, "--nictype1", "82540EM"]
    end
    
    # Network stability provisioning for AlmaLinux - this is the corrected version
    db.vm.provision "shell", name: "network-setup", inline: <<-SHELL
      echo "=== Configuring Network Stability for Database Server ==="
      
      # Fix DNF configuration - add to main config file instead of non-existent drop-in directory
      # This resolves the "/etc/dnf/dnf.conf.d/99robust.conf: No such file or directory" error
      echo "Configuring DNF for robust package management..."
      cat >> /etc/dnf/dnf.conf << 'EOF'

# Network stability settings added by Vagrant provisioning
timeout=120
retries=20
minrate=1000
max_parallel_downloads=3
metadata_expire=3600
fastestmirror=True
EOF
      
      # Enable systemd-resolved for DNS caching (matching Ubuntu's behavior)
      # This solves the 30 consecutive DNS resolution failures
      echo "Enabling systemd-resolved for DNS caching..."
      systemctl enable --now systemd-resolved
      
      # Configure systemd-resolved with robust DNS settings
      cat > /etc/systemd/resolved.conf << 'EOF'
[Resolve]
DNS=8.8.8.8 1.1.1.1
FallbackDNS=8.8.4.4 1.0.0.1
Cache=yes
DNSStubListener=yes
EOF
      
      # Link the systemd-resolved stub resolver (like Ubuntu does by default)
      ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
      
      # Restart systemd-resolved to apply changes
      systemctl restart systemd-resolved
      
      # Test DNS resolution with improved logic
      echo "Testing DNS resolution with systemd-resolved caching..."
      for i in {1..10}; do
        if nslookup repo.almalinux.org > /dev/null 2>&1; then
          echo "DNS resolution working with caching enabled!"
          break
        fi
        echo "Attempt $i: Waiting for DNS to stabilize..."
        sleep 3
      done
      
      # Test repository connectivity and configure alternatives if needed
      echo "Testing repository connectivity..."
      if ! curl -I --connect-timeout 10 http://repo.almalinux.org/almalinux/ > /dev/null 2>&1; then
        echo "Primary repository unreachable, configuring reliable mirrors..."
        
        # Create backup repositories with reliable mirrors
        cat > /etc/yum.repos.d/almalinux-reliable.repo << 'EOF'
[baseos-reliable]
name=AlmaLinux $releasever - BaseOS (Reliable Mirror)
baseurl=http://mirrors.cloudflare.com/almalinux/$releasever/BaseOS/$basearch/os/
enabled=1
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux

[appstream-reliable]
name=AlmaLinux $releasever - AppStream (Reliable Mirror)
baseurl=http://mirrors.cloudflare.com/almalinux/$releasever/AppStream/$basearch/os/
enabled=1
gpgcheck=1
gpgkey=file:///etc/pki/rpm-gpg/RPM-GPG-KEY-AlmaLinux
EOF
        
        # Temporarily disable problematic repositories
        dnf config-manager --disable baseos appstream > /dev/null 2>&1 || true
      fi
      
      echo "Network configuration completed for database server"
      echo "DNS caching enabled - should eliminate resolution timeouts"
    SHELL
    
    # Database provisioning
    db.vm.provision "shell", path: "scripts/provision-db-centos.sh"
  end
end