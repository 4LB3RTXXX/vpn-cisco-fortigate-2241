#!/bin/bash
# Pruebas desde PC-VLAN30-2241

echo "== Direccion IP recibida por DHCP =="
ip -4 a show ens3

echo "== Gateway de la VLAN 30 =="
ping -c 3 10.22.41.1

echo "== Salida a Internet =="
ping -c 3 8.8.8.8

echo "== Servidor de la sede a traves del tunel =="
ping -c 4 10.22.42.2

echo "== HTTPS del servidor =="
curl -k https://10.22.42.2

echo "== Puerto SSH del servidor =="
nc -zv -w 5 10.22.42.2 22

echo "== Recorrido hacia el servidor =="
traceroute -n 10.22.42.2

echo "== Recorrido hacia Internet =="
traceroute -n 8.8.8.8
