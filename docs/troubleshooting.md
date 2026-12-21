
# Nexora Technologies – Troubleshooting Report

## Incident: Application Service Unavailable

### 1. Problem Description

The Nexora application was deliberately stopped using
the systemctl stop command as part of the DevOps
troubleshooting assessment.

After stopping the application, requests sent through
Nginx returned HTTP 502 Bad Gateway.

### 2. Diagnosis

The following commands were used:

- systemctl status nexora
- journalctl -u nexora
- systemctl status nginx
- tail -n 15 /var/log/nginx/error.log

The investigation showed that the Nexora application
service was inactive, while Nginx remained active.

The Nginx error log indicated that the upstream
application server was unavailable.

### 3. Root Cause

The Gunicorn application server was stopped.

Therefore, Nginx could not communicate with the
application at 127.0.0.1:8000.

### 4. Solution

The application was restarted using:

sudo systemctl start nexora

### 5. Verification

The following command was executed:

curl -i http://127.0.0.1/health

The application returned HTTP 200 OK with a healthy
status response.

### 6. Conclusion

The issue was diagnosed and resolved successfully.

This exercise demonstrated the relationship between
Nginx, Gunicorn and the Flask application, as well as
the importance of service monitoring and recovery.
