
# Nexora Technologies – Infrastructure Management System

A DevOps 1 End Term Project developed as part of the
B.Tech Computer Science programme.

## 1. Project Overview

Nexora Technologies is a fictional Mumbai-based IT company
created for this academic project.

The project demonstrates how a web application can be
developed, deployed, secured, monitored and maintained
using DevOps practices.

The application provides a professional company website
and an infrastructure dashboard that displays server
resource information.

## 2. Features

- Professional company website
- About Us and Services pages
- Infrastructure monitoring dashboard
- Flask application backend
- Application health endpoint
- CPU, memory and disk monitoring
- Nginx reverse proxy
- Gunicorn application server
- systemd service management
- SSH key authentication
- UFW firewall configuration
- Automated monitoring using Bash
- Automated setup script
- Git and GitHub version control

## 3. Technology Stack

| Technology | Purpose |
|---|---|
| Ubuntu 24.04 | Server operating system |
| Python | Backend programming |
| Flask | Web application framework |
| HTML and CSS | Frontend development |
| JavaScript | Frontend interactivity |
| Gunicorn | Application server |
| Nginx | Reverse proxy |
| systemd | Service management |
| UFW | Firewall |
| Bash | Automation and monitoring |
| Git | Version control |
| GitHub | Repository hosting |

## 4. Architecture

Browser
   |
   v
UFW Firewall
   |
   v
Nginx (Port 80)
   |
   v
Gunicorn (127.0.0.1:8000)
   |
   v
Flask Application

systemd manages the application service.

monitor.sh collects CPU, memory, disk and application
health information.

setup.sh automates server configuration.

## 5. Project Structure

nexora-infrastructure-management/
|
|-- app/
|   |-- app.py
|   |-- templates/
|   |-- static/
|
|-- config/
|   |-- nexora.env.example
|
|-- deploy/
|   |-- nexora.service
|   |-- nginx-nexora
|
|-- scripts/
|   |-- monitor.sh
|   |-- setup.sh
|
|-- docs/
|   |-- architecture.md
|   |-- troubleshooting.md
|
|-- requirements.txt
|-- .gitignore
|-- README.md

## 6. Local Development Setup

Clone the repository:

git clone https://github.com/mileesha-vannan/nexora-infrastructure-management.git

Enter the project directory:

cd nexora-infrastructure-management

Create a virtual environment:

python3 -m venv .venv

Activate it:

source .venv/bin/activate

Install the dependencies:

pip install -r requirements.txt

Create the local environment configuration:

cp config/nexora.env.example config/nexora.env

Replace the example secret key with a unique secret
before running the application.

Run the application:

python -m app.app

Open:

http://127.0.0.1:5000

## 7. Production Deployment

On a fresh Ubuntu VM, run:

sudo bash scripts/setup.sh

The setup script installs the required packages,
prepares the application environment and configures
Nexora, Gunicorn, systemd, Nginx and UFW.

The production application is accessible at:

http://127.0.0.1

## 8. Monitoring

Run the monitoring script:

sudo -u nexora /opt/nexora/scripts/monitor.sh

The script checks:

- CPU utilization
- Memory utilization
- Disk utilization
- Application health

Monitoring records are stored at:

/var/log/nexora/monitor.log

The monitoring script is scheduled through cron.

## 9. Health Endpoint

Application health:

http://127.0.0.1/health

System monitoring API:

http://127.0.0.1/api/system

## 10. Troubleshooting

Refer to docs/troubleshooting.md for the documented
application failure, diagnosis and recovery procedure.

## 11. Security

- Dedicated Linux service user
- Restricted file permissions
- SSH key-based authentication
- SSH password authentication disabled
- UFW firewall rules
- Private environment configuration
- Gunicorn bound to localhost

## 12. Academic Project

Course: DevOps 1  
Course Code: STDE202  
Project: Nexora Technologies – Infrastructure Management System

This is a fictional company and an academic demonstration
of application deployment and DevOps practices.

