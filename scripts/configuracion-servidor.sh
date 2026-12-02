#!/bin/bash
# Servidor de la sede (SRV-SEDE-2241): web con HTTPS y acceso SSH

sudo hostnamectl set-hostname srv-sede-2241
sudo systemctl disable --now unattended-upgrades
sudo apt update
sudo apt install -y apache2 openssh-server
sudo a2enmod ssl
sudo a2ensite default-ssl
echo "<h1>Servidor SEDE - Albert Euclides Garcia - 2025-2241</h1>" | sudo tee /var/www/html/index.html > /dev/null
sudo systemctl enable --now ssh
sudo systemctl restart apache2
sudo ss -tlnp | grep -E ':(22|443)'
