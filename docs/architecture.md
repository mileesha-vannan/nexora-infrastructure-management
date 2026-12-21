
# Nexora Technologies – System Architecture

## 1. Overview

Nexora Technologies uses a Flask-based web application
deployed on an Ubuntu server.

Nginx acts as a reverse proxy, while Gunicorn runs the
Python application. systemd manages the application
as a background service.

## 2. Request Flow

Browser
   |
   v
HTTP Request
   |
   v
UFW Firewall
   |
   v
Nginx – Port 80
   |
   v
Gunicorn – 127.0.0.1:8000
   |
   v
Flask Application
   |
   v
HTTP Response

## 3. Network Components

### DNS

DNS translates domain names into IP addresses.
For the local demonstration, the application is accessed
through the loopback address 127.0.0.1.

### IP

An IP address identifies a device or network interface
for communication.

127.0.0.1 is the loopback address, which refers to
the same computer.

### Ports

22  – SSH
80  – HTTP
443 – HTTPS
8000 – Gunicorn (localhost only)

## 4. Application Components

Flask:
Handles application routes, pages and API requests.

Gunicorn:
Runs the Flask application as a production
application server.

Nginx:
Receives browser requests and forwards them to
Gunicorn through the local interface.

systemd:
Starts, stops and monitors the application service.

UFW:
Controls incoming network connections.

## 5. Monitoring

monitor.sh collects CPU, memory and disk information
and checks the /health endpoint.

The results are recorded with timestamps in:

/var/log/nexora/monitor.log

Cron executes the monitoring script every five minutes.

## 6. Automation

setup.sh installs packages, creates application
directories, prepares the Python environment,
configures services and verifies application health.

