# 🚀 DevOps Simple Infrastructure Project

This project demonstrates a simple DevOps infrastructure using **Vagrant**, **VirtualBox**, **AlmaLinux** (for the database), **Ubuntu** (for the web server), **MySQL/MariaDB**, and **Nginx**. It provisions two VMs: a web server and a database server, with automated setup and demo data.

---

## 📁 Project Structure

```plaintext
.
├── Vagrantfile
├── scripts/
│   ├── provision-db-centos.sh
│   └── provision-web-ubuntu.sh
├── database/
│   ├── create-table.sql
│   └── insert-demo-data.sql
├── website/
│   ├── index.html
│   └── health.html
```

---

## 🖥️ Vagrant Machines

### 1. Web Server (`web-server`)
- **Box:** Ubuntu 24.04
- **Hostname:** `web-server`
- **Private IP:** `192.168.56.10`
- **Provisioning:** Runs `scripts/provision-web-ubuntu.sh`
- **Web Content:** Synced from `website/` to `/var/www/html`
- **Services:** Nginx, Git, Curl
- **Firewall:** UFW enabled for Nginx
- **Health Check:** [`http://192.168.56.10/health.html`](http://192.168.56.10/health.html)

### 2. Database Server (`db-server`)
- **Box:** AlmaLinux 8
- **Hostname:** `db-server`
- **Private IP:** `192.168.56.20`
- **Port Forwarding:** Host port `3307` → Guest port `3306`
- **Provisioning:** Runs `scripts/provision-db-centos.sh`
- **Database:** MySQL or MariaDB (auto fallback)
- **Demo Database:** `demo_db` with table `users` and demo data

---

## 🔑 Database Credentials

| Role      | Username   | Password   | Database  | Host/IP           | Port  |
|-----------|------------|------------|-----------|-------------------|-------|
| Admin     | root       | rootpass   | all       | 192.168.56.20     | 3306  |
| Demo User | demouser   | demopass   | demo_db   | 192.168.56.20     | 3306  |

**Connection URL (from host):**
```text
mysql://demouser:demopass@localhost:3307/demo_db
```

---

## 🚦 Usage

### 1. Prerequisites

- [Vagrant](https://www.vagrantup.com/)
- [VirtualBox](https://www.virtualbox.org/)

### 2. Start the Infrastructure

```sh
vagrant up
```

This will:
- Create and configure both VMs
- Provision the database and web server
- Set up demo data and web content

### 3. Access the Web Server

- Open [`http://192.168.56.10`](http://192.168.56.10) in your browser (from your host, if on the same private network)
- Health check: [`http://192.168.56.10/health.html`](http://192.168.56.10/health.html)

### 4. Access the Database

- From your host:  
  ```sh
  mysql -h localhost -P 3307 -u demouser -pdemopass demo_db
  ```
- From the web server:  
  ```sh
  mysql -h 192.168.56.20 -u demouser -pdemopass demo_db
  ```

---

## 👥 Demo Data

The `users` table is created and populated with demo users (see `database/create-table.sql` and `database/insert-demo-data.sql`).

---

## 🛠️ Scripts

- `scripts/provision-db-centos.sh`: Installs and configures MySQL/MariaDB, creates users, sets up demo data, configures firewall.
- `scripts/provision-web-ubuntu.sh`: Installs Nginx, deploys website, sets up health check, configures firewall.

---

## 🌐 Website

- `website/index.html`: Main landing page for the web server.
- `website/health.html`: Simple health check endpoint.

---

## 📝 Notes

- The provisioning scripts include robust retry and error handling for network and package manager issues.
- The web server will attempt to clone a sample website; if it fails, a simple HTML page is created.
- All credentials and demo data are for demonstration purposes only.

---
