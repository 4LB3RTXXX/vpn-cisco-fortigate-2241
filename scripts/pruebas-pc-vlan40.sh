#!/bin/bash
# Pruebas desde PC-VLAN40-2241

echo "== Direccion IP recibida por DHCP =="
ip -4 a show ens3

echo "== Gateway de la VLAN 40 =="
ping -c 3 10.22.41.129

echo "== Salida a Internet =="
ping -c 3 8.8.8.8

echo "== Servidor de la sede (debe fallar) =="
ping -c 4 10.22.42.2

echo "== HTTPS del servidor (debe fallar) =="
curl -k --max-time 5 https://10.22.42.2

echo "== Puerto SSH del servidor (debe fallar) =="
nc -zv -w 5 10.22.42.2 22
