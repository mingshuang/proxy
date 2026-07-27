#!/bin/bash

# Setup script for V2Ray proxy server with TLS camouflage on AWS
# Supports both Ubuntu/Debian and Amazon Linux

echo "=== V2Ray Proxy Server Setup with SSL Certificate ==="

# Detect OS
if [ -f /etc/os-release ]; then
    . /etc/os-release
    OS=$ID
else
    echo "Cannot detect OS. Exiting."
    exit 1
fi

# Function to install packages based on OS
install_packages() {
    if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
        echo "Updating system packages (Ubuntu/Debian)..."
        sudo apt-get update
        sudo apt-get upgrade -y
        sudo apt-get install -y certbot curl
    elif [[ "$OS" == "amzn" ]]; then
        echo "Updating system packages (Amazon Linux)..."
        sudo dnf update -y
        sudo dnf install -y certbot curl
    else
        echo "Unsupported OS: $OS"
        exit 1
    fi
}

# Install system packages
install_packages

# Install Docker if not present
if ! command -v docker &> /dev/null; then
    echo "Installing Docker..."
    curl -fsSL https://get.docker.com -o get-docker.sh
    sudo sh get-docker.sh
    sudo usermod -aG docker $USER
    rm get-docker.sh
fi

# Install Docker Compose if not present
if ! command -v docker-compose &> /dev/null; then
    echo "Installing Docker Compose..."
    sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
    sudo chmod +x /usr/local/bin/docker-compose
fi

# Configure firewall based on OS
echo "Configuring firewall..."
if [[ "$OS" == "ubuntu" || "$OS" == "debian" ]]; then
    sudo ufw allow 80/tcp
    sudo ufw allow 443/tcp
    sudo ufw allow 22/tcp
    sudo ufw --force enable
elif [[ "$OS" == "amzn" ]]; then
    # Amazon Linux uses iptables, but AWS Security Groups handle most firewall rules
    echo "Note: Configure AWS Security Groups to allow ports 80, 443, and 22"
fi

# Generate UUID for V2Ray
echo "Generating UUID..."
UUID=$(cat /proc/sys/kernel/random/uuid)
echo "Your UUID: $UUID"
echo "Save this UUID - you'll need it for client configuration!"
echo "$UUID" > uuid.txt

# Update v2ray config with UUID
sed -i "s/GENERATE_UUID_HERE/$UUID/g" v2ray-config.json

# Create certs directory
mkdir -p certs

# Prompt for domain name
echo ""
read -p "Enter your domain name (e.g., p.peakx.dpdns.org): " DOMAIN_NAME

if [ -z "$DOMAIN_NAME" ]; then
    echo "Domain name is required. Creating self-signed certificate as fallback..."
    # Generate self-signed certificate
    openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
        -keyout certs/privkey.pem \
        -out certs/fullchain.pem \
        -subj "/C=US/ST=State/L=City/O=Organization/CN=localhost"
    echo "Self-signed certificate created. You'll need 'Allow Insecure' in client apps."
else
    echo "Obtaining Let's Encrypt SSL certificate for $DOMAIN_NAME..."
    
    # Stop any running containers that might use port 80/443
    sudo docker stop $(sudo docker ps -q) 2>/dev/null || true
    
    # Get SSL certificate
    sudo certbot certonly --standalone -d "$DOMAIN_NAME" \
        --email "admin@$DOMAIN_NAME" \
        --agree-tos \
        --non-interactive
    
    if [ $? -eq 0 ]; then
        echo "SSL certificate obtained successfully!"
        # Copy certificates
        sudo cp "/etc/letsencrypt/live/$DOMAIN_NAME/fullchain.pem" certs/
        sudo cp "/etc/letsencrypt/live/$DOMAIN_NAME/privkey.pem" certs/
        sudo chown -R $USER:$USER certs/
        
        # Set up auto-renewal
        echo "Setting up automatic certificate renewal..."
        (crontab -l 2>/dev/null; echo "0 12 * * * /usr/bin/certbot renew --quiet --deploy-hook 'cp /etc/letsencrypt/live/$DOMAIN_NAME/*.pem ~/v2ray-proxy/certs/ && chown $USER:$USER ~/v2ray-proxy/certs/*.pem && cd ~/v2ray-proxy && docker-compose restart'") | crontab -
        
        echo "Domain: $DOMAIN_NAME" > domain.txt
        echo "SSL certificate will auto-renew and restart containers."
    else
        echo "Failed to obtain SSL certificate. Creating self-signed certificate as fallback..."
        openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
            -keyout certs/privkey.pem \
            -out certs/fullchain.pem \
            -subj "/C=US/ST=State/L=City/O=Organization/CN=$DOMAIN_NAME"
        echo "Self-signed certificate created. You'll need 'Allow Insecure' in client apps."
    fi
fi

# Enable BBR for better performance
echo "Enabling BBR TCP congestion control..."
echo "net.core.default_qdisc=fq" | sudo tee -a /etc/sysctl.conf
echo "net.ipv4.tcp_congestion_control=bbr" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p

# Start the services
echo "Starting V2Ray proxy server..."
sudo docker-compose up -d

echo ""
echo "=== Setup Complete ==="
echo "UUID: $UUID (saved to uuid.txt)"
if [ ! -z "$DOMAIN_NAME" ]; then
    echo "Domain: $DOMAIN_NAME (saved to domain.txt)"
fi
echo ""
echo "Server is running on port 443"
echo "Use the UUID above in your V2Ray client configuration"
echo ""
echo "VMess configuration:"
echo "- Address: ${DOMAIN_NAME:-$(curl -s ifconfig.me)}"
echo "- Port: 443"
echo "- UUID: $UUID"
echo "- Network: ws"
echo "- Path: /api/v1/stream"
echo "- TLS: enabled"
if [ -f "/etc/letsencrypt/live/$DOMAIN_NAME/fullchain.pem" ]; then
    echo "- Allow Insecure: OFF (valid SSL certificate)"
else
    echo "- Allow Insecure: ON (self-signed certificate)"
fi
