# Laboratorio M1: VPN IPsec entre un router Cisco y un FortiGate

**Autor:** Albert Euclides Garcia · **Matrícula:** 2025-2241

## Video de la demostración

[Ver la demostración en YouTube](https://www.youtube.com/watch?v=Uw_jSh2Sqtw)

---

## Contenido

1. [Propósito del laboratorio](#1-propósito-del-laboratorio)
2. [Topología](#2-topología)
3. [Direccionamiento](#3-direccionamiento)
4. [Descripción de lo implementado](#4-descripción-de-lo-implementado)
5. [Cumplimiento de los objetivos](#5-cumplimiento-de-los-objetivos)
6. [Pruebas de validación](#6-pruebas-de-validación)
7. [Estructura del repositorio](#7-estructura-del-repositorio)
8. [Notas](#8-notas)

---

## 1. Propósito del laboratorio

Una sucursal con equipos Cisco debe conectarse a la sede central, protegida con un FortiGate, mediante una VPN IPsec sitio a sitio. El laboratorio implementa:

- Direccionamiento basado en la matrícula y nombres de equipo con la matrícula.
- LAN de la sucursal con las VLAN 30 y 40 (router-on-a-stick), DHCP y NAT hacia Internet.
- Túnel IPsec entre el router Cisco y el FortiGate, con exención de NAT para el tráfico del túnel.
- Tráfico selectivo: solo la VLAN 30 cruza el túnel y la VLAN 40 no llega al servidor.
- Verificación de la dependencia del túnel: traceroute, pérdida de comunicación al bajarlo y recuperación, con logs en el FortiGate.

Toda la configuración y la demostración del FortiGate se hicieron por la interfaz gráfica (GUI).

---

## 2. Topología

![Topología en GNS3](image/01-topologia-gns3.png)

```mermaid
flowchart LR
    NAT1["NAT1"] --- ISP["ISP-2241"]
    ISP ---|"22.41.6.0/30"| R["R-SUCURSAL-2241"]
    ISP ---|"22.41.5.0/30"| FG["FG-SEDE-2241"]
    R --- SW["SW-SUCURSAL-2241"]
    SW --- PC30["PC-VLAN30-2241"]
    SW --- PC40["PC-VLAN40-2241"]
    FG --- SRV["SRV-SEDE-2241"]
    FG --- CLOUD["Cloud1 (gestión)"]
```

### Equipos

| Equipo | Función | Plataforma |
|---|---|---|
| `ISP-2241` | ISP con direcciones públicas y NAT hacia Internet | Router Cisco |
| `R-SUCURSAL-2241` | Router de la sucursal: router-on-a-stick, DHCP, NAT y extremo IPsec | Router Cisco |
| `SW-SUCURSAL-2241` | Switch de la sucursal con las VLAN 30 y 40 | Cisco IOSvL2 |
| `FG-SEDE-2241` | Firewall de la sede y extremo IPsec | FortiGate-VM 7.0.9 |
| `PC-VLAN30-2241` | Usuario de la VLAN 30 | Ubuntu Server |
| `PC-VLAN40-2241` | Usuario de la VLAN 40 | Ubuntu Server |
| `SRV-SEDE-2241` | Servidor web (HTTPS) y SSH de la sede | Ubuntu Server |
| `NAT1` | Salida a Internet del laboratorio | GNS3 |
| `Cloud1` | Acceso de gestión a la GUI del FortiGate | GNS3 |

### Conexiones

| Desde | Hacia |
|---|---|
| `NAT1` | `ISP-2241` FastEthernet0/0 |
| `ISP-2241` FastEthernet1/0 | `FG-SEDE-2241` port1 |
| `ISP-2241` FastEthernet1/1 | `R-SUCURSAL-2241` FastEthernet1/0 |
| `R-SUCURSAL-2241` FastEthernet1/1 | `SW-SUCURSAL-2241` GigabitEthernet0/0 (troncal) |
| `SW-SUCURSAL-2241` GigabitEthernet0/1 | `PC-VLAN30-2241` |
| `SW-SUCURSAL-2241` GigabitEthernet0/2 | `PC-VLAN40-2241` |
| `FG-SEDE-2241` port2 | `SRV-SEDE-2241` |
| `FG-SEDE-2241` port3 | `Cloud1` |

---

## 3. Direccionamiento

El direccionamiento se construye a partir de la matrícula 2025-2241: los dos últimos pares (22 y 41) forman las redes `10.22.41.0` para la sucursal, `10.22.42.0` para la sede y `22.41.x.0` para los enlaces públicos.

| Segmento | Red | Máscara | Gateway | Rango utilizable | Observaciones |
|---|---|---|---|---|---|
| VLAN 30 (sucursal) | 10.22.41.0/25 | 255.255.255.128 | 10.22.41.1 | .1 – .126 | DHCP .10 – .100 |
| VLAN 40 (sucursal) | 10.22.41.128/25 | 255.255.255.128 | 10.22.41.129 | .129 – .254 | DHCP .140 – .200 |
| Servidor (sede) | 10.22.42.0/28 | 255.255.255.240 | 10.22.42.1 | .1 – .14 | Servidor 10.22.42.2 |
| ISP ↔ FortiGate | 22.41.5.0/30 | 255.255.255.252 | — | .1 – .2 | ISP .1, FortiGate .2 |
| ISP ↔ sucursal | 22.41.6.0/30 | 255.255.255.252 | — | .1 – .2 | ISP .1, router .2 |
| Gestión FortiGate | 192.168.237.0/24 | 255.255.255.0 | — | — | FortiGate .2 |

### Interfaces por equipo

| Equipo | Interfaz | Dirección | Descripción |
|---|---|---|---|
| `ISP-2241` | FastEthernet0/0 | DHCP | Hacia `NAT1` (NAT outside) |
| `ISP-2241` | FastEthernet1/0 | 22.41.5.1/30 | Hacia el FortiGate |
| `ISP-2241` | FastEthernet1/1 | 22.41.6.1/30 | Hacia la sucursal |
| `R-SUCURSAL-2241` | FastEthernet1/0 | 22.41.6.2/30 | WAN hacia el ISP |
| `R-SUCURSAL-2241` | FastEthernet1/1.30 | 10.22.41.1/25 | Gateway de la VLAN 30 |
| `R-SUCURSAL-2241` | FastEthernet1/1.40 | 10.22.41.129/25 | Gateway de la VLAN 40 |
| `FG-SEDE-2241` | port1 (WAN-ISP) | 22.41.5.2/30 | WAN hacia el ISP |
| `FG-SEDE-2241` | port2 (LAN-SERVIDOR) | 10.22.42.1/28 | Gateway del servidor |
| `FG-SEDE-2241` | port3 | 192.168.237.2/24 | Gestión por GUI |
| `SRV-SEDE-2241` | ens3 | 10.22.42.2/28 | Gateway 10.22.42.1 |
| `PC-VLAN30-2241` | ens3 | DHCP (10.22.41.10) | VLAN 30 |
| `PC-VLAN40-2241` | ens3 | DHCP (10.22.41.140) | VLAN 40 |

---

## 4. Descripción de lo implementado

### 4.1 ISP-2241

- Interfaz FastEthernet0/0 por DHCP hacia `NAT1` y como interfaz externa del NAT.
- Enlaces públicos 22.41.5.0/30 (FortiGate) y 22.41.6.0/30 (sucursal).
- NAT por sobrecarga para el rango 22.41.0.0/16 hacia Internet.

### 4.2 SW-SUCURSAL-2241

- VLAN 30 (`USUARIOS-30`), VLAN 40 (`USUARIOS-40`) y VLAN 999 como nativa.
- Gi0/0 en troncal 802.1Q hacia el router, con las VLAN 30 y 40 permitidas y VLAN nativa 999.
- Gi0/1 en acceso VLAN 30 y Gi0/2 en acceso VLAN 40, con PortFast y BPDU Guard.

### 4.3 R-SUCURSAL-2241

- **Router-on-a-stick:** subinterfaces FastEthernet1/1.30 y FastEthernet1/1.40 con encapsulación dot1Q.
- **DHCP:** un pool por VLAN (`VLAN30` y `VLAN40`).
- **NAT hacia Internet:** sobrecarga (PAT) por FastEthernet1/0 con la ACL `NAT-INTERNET`.
- **Exención de NAT:** la primera línea de `NAT-INTERNET` niega el tráfico de la VLAN 30 hacia la red del servidor, para que viaje por el túnel sin traducirse.
- **Túnel IPsec:** política ISAKMP, clave precompartida, transform-set y crypto map aplicado a FastEthernet1/0.
- **Tráfico selectivo:** la ACL `VPN-TRAFFIC` solo incluye la VLAN 30 hacia la red del servidor.
- **Bloqueo de la VLAN 40:** la ACL `BLOQUEO-VLAN40` en la subinterfaz FastEthernet1/1.40 niega explícitamente su tráfico hacia la red del servidor.

```
crypto isakmp policy 10
 encryption des
 hash sha
 authentication pre-share
 group 5
 lifetime 86400
crypto isakmp keepalive 10 3 periodic
crypto ipsec transform-set TS-FG esp-des esp-sha-hmac
 mode tunnel
ip access-list extended VPN-TRAFFIC
 permit ip 10.22.41.0 0.0.0.127 10.22.42.0 0.0.0.15
crypto map VPN-MAP 10 ipsec-isakmp
 set peer 22.41.5.2
 set transform-set TS-FG
 set pfs group5
 set security-association lifetime seconds 43200
 match address VPN-TRAFFIC
ip access-list extended NAT-INTERNET
 5 deny ip 10.22.41.0 0.0.0.127 10.22.42.0 0.0.0.15
 10 permit ip 10.22.41.0 0.0.0.255 any
ip access-list extended BLOQUEO-VLAN40
 deny ip 10.22.41.128 0.0.0.127 10.22.42.0 0.0.0.15
 permit ip any any
```

### 4.4 FG-SEDE-2241 (todo por GUI)

**Interfaces y rutas**

| Elemento | Valor |
|---|---|
| port1 (WAN-ISP) | 22.41.5.2/30 |
| port2 (LAN-SERVIDOR) | 10.22.42.1/28 |
| port3 | 192.168.237.2/24 |
| Ruta por defecto | 0.0.0.0/0 por 22.41.5.1 (port1) |
| Ruta hacia la sucursal | 10.22.41.0/25 por la interfaz de túnel `VPN-SUCURSAL` |

**Túnel IPsec `VPN-SUCURSAL`**

| Parámetro | Fase 1 | Fase 2 (`P2-SUCURSAL`) |
|---|---|---|
| Peer / selectores | 22.41.6.2 por port1 | 10.22.42.0/28 ↔ 10.22.41.0/25 |
| Versión y modo | IKEv1, Main | — |
| Autenticación | Clave precompartida | — |
| Cifrado y hash | DES / SHA1 | DES / SHA1 |
| Grupo Diffie-Hellman | 5 | 5 (PFS) |
| Vida de la clave | 86400 s | 43200 s |
| DPD | On Demand | — |

**Políticas de firewall**

| Nombre | Entrada | Salida | Origen | Destino | NAT |
|---|---|---|---|---|---|
| `SUCURSAL-A-SEDE` | `VPN-SUCURSAL` | port2 | `SUCURSAL-VLAN30` (10.22.41.0/25) | `SRV-SEDE` (10.22.42.2) | Desactivado |
| `SEDE-A-SUCURSAL` | port2 | `VPN-SUCURSAL` | `SRV-SEDE` | `SUCURSAL-VLAN30` | Desactivado |
| `SEDE-A-INTERNET` | port2 | port1 | `SRV-SEDE` | all | Activado |

### 4.5 SRV-SEDE-2241

- Dirección estática 10.22.42.2/28 con gateway 10.22.42.1.
- Servidor web Apache con HTTPS (puerto 443) mediante un certificado autofirmado.
- Servicio SSH (puerto 22).

---

## 5. Cumplimiento de los objetivos

| # | Objetivo | Puntos | Cómo se cumple | Evidencia |
|---|---|---|---|---|
| 1 | Direccionamiento y conectividad base | 1 | Direccionamiento por matrícula y hostnames con la matrícula | [5.1](#51-objetivo-1-direccionamiento-y-conectividad-base) |
| 2 | LAN de la sucursal | 2 | Router-on-a-stick, DHCP y NAT | [5.2](#52-objetivo-2-lan-de-la-sucursal) |
| 3 | Túnel IPsec | 2 | Túnel Cisco ↔ FortiGate con exención de NAT | [5.3](#53-objetivo-3-túnel-ipsec) |
| 4 | Tráfico selectivo | 2 | Solo la VLAN 30 cruza el túnel | [5.4](#54-objetivo-4-tráfico-selectivo) |
| 5 | Dependencia y verificación | 2 | Traceroute, caída, recuperación y logs | [5.5](#55-objetivo-5-dependencia-y-verificación) |
| 6 | Repositorio de GitHub | 1 | Este repositorio | [7](#7-estructura-del-repositorio) |

### 5.1 Objetivo 1: direccionamiento y conectividad base

Todos los equipos de red llevan la matrícula en el nombre y la topología muestra el nombre y la matrícula (imagen 1).

**ISP-2241**

![Interfaces del ISP](image/02-isp-interfaces.png)

**R-SUCURSAL-2241**

![Interfaces del router de la sucursal](image/03-r-sucursal-interfaces.png)

**FG-SEDE-2241**

![Interfaces del FortiGate](image/04-fg-interfaces.png)

![Rutas del FortiGate](image/05-fg-rutas.png)

### 5.2 Objetivo 2: LAN de la sucursal

**VLAN y troncal en el switch**

![VLAN del switch](image/06-sw-vlan-brief.png)

![Troncal del switch](image/07-sw-trunk.png)

**Subinterfaces y pools DHCP del router**

![Subinterfaces del router](image/08-r-subinterfaces.png)

![Pools DHCP](image/09-r-dhcp-pools.png)

**Usuarios con DHCP y salida a Internet**

![PC de la VLAN 30 con DHCP y salida a Internet](image/10-pc-vlan30-dhcp-internet.png)

![PC de la VLAN 40 con DHCP y salida a Internet](image/11-pc-vlan40-dhcp-internet.png)

![Asignaciones DHCP](image/12-r-dhcp-binding.png)

**NAT hacia Internet**

![Traducciones NAT](image/13-r-nat-translations.png)

### 5.3 Objetivo 3: túnel IPsec

**Configuración en el FortiGate (GUI)**

![Fase 1 del túnel](image/14-fg-fase1.png)

![Fase 2 del túnel](image/15-fg-fase2.png)

![Políticas de firewall](image/17-fg-politicas.png)

**Configuración en el router Cisco**

![Configuración criptográfica](image/16-r-crypto-config.png)

**Exención de NAT**

La primera línea de la ACL `NAT-INTERNET` niega la VLAN 30 hacia el servidor y acumula coincidencias cuando el tráfico viaja por el túnel. En el FortiGate, las políticas del túnel tienen el NAT desactivado.

![ACL de exención de NAT](image/18-r-nat-exencion.png)

**Asociaciones de seguridad en ambos extremos**

![Túnel activo en el FortiGate](image/19-fg-ipsec-monitor.png)

![Fase 1 en el router](image/20-r-isakmp-sa.png)

![Fase 2 en el router](image/21-r-ipsec-sa.png)

### 5.4 Objetivo 4: tráfico selectivo

**Servidor de la sede**

![Red y servicios del servidor](image/22-srv-red-servicios.png)

**La VLAN 30 cruza el túnel**

![ACL del tráfico del túnel](image/23-r-acl-vpn-traffic.png)

![Acceso de la VLAN 30 al servidor](image/24-vlan30-acceso-servidor.png)

**La VLAN 40 no llega al servidor**

![Sin acceso de la VLAN 40](image/25-vlan40-sin-acceso.png)

![ACL de bloqueo de la VLAN 40](image/26-r-acl-bloqueo-vlan40.png)

```mermaid
flowchart LR
    V30["VLAN 30 · 10.22.41.0/25"] -->|"cifrado IPsec"| T(("Túnel")) --> S["Servidor · 10.22.42.0/28"]
    V40["VLAN 40 · 10.22.41.128/25"] -.->|"bloqueada por ACL"| X["Sin acceso"]
```

### 5.5 Objetivo 5: dependencia y verificación

**Traceroute**

Hacia el servidor, el recorrido no muestra el ISP (22.41.6.1): el tráfico viaja dentro del túnel. Hacia Internet sí pasa por el ISP.

![Traceroute](image/27-traceroute.png)

**Túnel activo**

![Ping con el túnel activo](image/28-ping-tunel-activo.png)

**Túnel caído**

Se deshabilita port1 en el FortiGate y la comunicación con el servidor se pierde.

![port1 deshabilitada](image/29-fg-port1-deshabilitada.png)

![Ping sin respuesta](image/30-ping-tunel-caido.png)

![Evento de túnel caído en los logs](image/31-fg-vpn-events-caido.png)

**Recuperación**

Al habilitar port1, el túnel se renegocia y la comunicación vuelve.

![port1 habilitada](image/32-fg-port1-habilitada.png)

![Ping recuperado](image/33-ping-recuperado.png)

![Túnel activo de nuevo](image/34-fg-ipsec-monitor-recuperado.png)

![Evento de recuperación en los logs](image/35-fg-vpn-events-recuperado.png)

### 5.6 Objetivo 6: repositorio

La estructura se describe en la siguiente sección.

---

## 6. Pruebas de validación

| # | Prueba | Equipo | Comando o acción | Resultado esperado | Evidencia |
|---|---|---|---|---|---|
| 1 | Conectividad base | `R-SUCURSAL-2241` | `show ip interface brief` | Interfaces y subinterfaces en up/up | 03 |
| 2 | VLAN y troncal | `SW-SUCURSAL-2241` | `show vlan brief`, `show interfaces trunk` | VLAN 30 y 40, troncal activo | 06, 07 |
| 3 | DHCP | `PC-VLAN30-2241`, `PC-VLAN40-2241` | `ip -4 a show ens3` | IP de su pool | 10, 11 |
| 4 | Salida a Internet | Ambas PC | `ping -c 3 8.8.8.8` | Respuesta | 10, 11 |
| 5 | NAT | `R-SUCURSAL-2241` | `show ip nat translations` | Traducciones activas | 13 |
| 6 | Fase 1 y fase 2 | `R-SUCURSAL-2241` | `show crypto isakmp sa`, `show crypto ipsec sa` | `QM_IDLE` y paquetes cifrados y descifrados | 20, 21 |
| 7 | Túnel en el FortiGate | `FG-SEDE-2241` | Dashboard → Network → IPsec | `VPN-SUCURSAL` en Up | 19 |
| 8 | Exención de NAT | `R-SUCURSAL-2241` | `show access-lists NAT-INTERNET` | Coincidencias en el `deny` | 18 |
| 9 | VLAN 30 al servidor | `PC-VLAN30-2241` | `ping`, `curl -k`, SSH | Respuesta | 24 |
| 10 | VLAN 40 al servidor | `PC-VLAN40-2241` | `ping`, `curl -k`, SSH | Sin respuesta | 25, 26 |
| 11 | Traceroute | `PC-VLAN30-2241` | `traceroute -n 10.22.42.2` | Sin el ISP en el recorrido | 27 |
| 12 | Caída del túnel | `FG-SEDE-2241` | Deshabilitar port1 | Ping sin respuesta y evento en los logs | 29, 30, 31 |
| 13 | Recuperación | `FG-SEDE-2241` | Habilitar port1 | Ping de nuevo y evento en los logs | 32, 33, 34, 35 |

---

## 7. Estructura del repositorio

```
.
├── README.md
├── image/
│   └── 01-topologia-gns3.png … 35-fg-vpn-events-recuperado.png
├── running-configs/
│   ├── ISP-2241.txt
│   ├── R-SUCURSAL-2241.txt
│   ├── SW-SUCURSAL-2241.txt
│   └── FG-SEDE-2241.conf
└── scripts/
    ├── comandos-verificacion-cisco.txt
    ├── configuracion-servidor.sh
    ├── netplan-srv-sede-2241.yaml
    ├── pruebas-pc-vlan30.sh
    └── pruebas-pc-vlan40.sh
```

- `running-configs/`: un archivo de configuración por cada equipo de red.
- `scripts/`: comandos de configuración del servidor y de pruebas utilizados.
- `image/`: capturas que respaldan cada requisito.

---

## 8. Notas

- La licencia de evaluación del FortiGate solo permite DES en las fases 1 y 2 del túnel; por eso el router Cisco usa los mismos algoritmos.
- La clave precompartida del túnel pertenece al laboratorio.
- El FortiGate se configuró y demostró únicamente por la GUI. La dirección de gestión de port3 se asignó desde la consola para poder acceder a ella.
