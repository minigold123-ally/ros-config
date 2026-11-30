# ==========================================
# 自动清理旧规则 (非常重要：必须带 comment 才能被清理)
# ==========================================
/routing table remove [find name~"rout"]
/ip route remove [find comment="VPN-ROUTE"]
/ip firewall mangle remove [find comment="VPN-MANGLE"]
/ip firewall filter remove [find comment="VPN-FILTER"]
/ip firewall address-list remove [find list~"IP_"]
/ip firewall address-list remove [find list="Lan"]

# ==========================================
# LAN 接口与 DHCP
# ==========================================
/ip address add address=192.168.41.254/24 interface=ether1 comment="LAN1"
/ip address add address=192.168.42.254/24 interface=ether2 comment="LAN2"
/ip address add address=192.168.43.254/24 interface=ether3 comment="LAN3"
/ip address add address=192.168.44.254/24 interface=ether4 comment="LAN4"
/ip address add address=192.168.45.254/24 interface=ether5 comment="LAN5"
/ip address add address=192.168.46.254/24 interface=ether6 comment="LAN6"
/ip address add address=192.168.47.254/24 interface=ether7 comment="LAN7"
/ip address add address=192.168.48.254/24 interface=ether8 comment="LAN8"
/ip address add address=192.168.49.254/24 interface=ether9 comment="LAN9"

:for i from=1 to=9 do={
  /ip pool add name=("pool".$i) ranges=("192.168.4".$i.".10-192.168.4".$i.".200")
  /ip dhcp-server add name=("dhcp".$i) interface=("ether".$i) address-pool=("pool".$i) disabled=no
  /ip dhcp-server network add address=("192.168.4".$i.".0/24") gateway=("192.168.4".$i.".254") dns-server=223.5.5.5,119.29.29.29
}

# ==========================================
# 路由表与分流地址列表
# ==========================================
:for i from=1 to=9 do={ /routing table add name=("rout".$i) fib }
:for i from=1 to=9 do={ /ip route add dst-address=0.0.0.0/0 gateway=("vpn".$i) routing-table=("rout".$i) comment="VPN-ROUTE" }

:for i from=1 to=9 do={ /ip firewall address-list add list=Lan address=("192.168.4".$i.".0/24") }
:for i from=1 to=9 do={ /ip firewall address-list add list=("IP_".$i) address=("192.168.4".$i.".0/24") }

# ==========================================
# Mangle 分流与 MSS 钳制
# ==========================================
:for i from=1 to=9 do={ /ip firewall mangle add chain=prerouting src-address-list=("IP_".$i) connection-mark=no-mark action=mark-connection new-connection-mark=("ut".$i) passthrough=yes comment="VPN-MANGLE" }
:for i from=1 to=9 do={ /ip firewall mangle add chain=prerouting src-address-list=("IP_".$i) connection-mark=("ut".$i) action=mark-routing new-routing-mark=("rout".$i) passthrough=no comment="VPN-MANGLE" }

/ip firewall mangle add chain=forward protocol=tcp tcp-flags=syn action=change-mss new-mss=clamp-to-pmtu passthrough=yes out-interface-list=WAN comment="VPN-MANGLE"

# ==========================================
# NAT 伪装 (带 IPsec 豁免)
# ==========================================
/ip firewall nat add chain=srcnat out-interface-list=WAN ipsec-policy=out,none action=masquerade

# ==========================================
# 核心防火墙 Filter 规则
# ==========================================
/ip firewall filter add chain=input connection-state=established,related action=accept comment="VPN-FILTER"
/ip firewall filter add chain=input connection-state=invalid action=drop comment="VPN-FILTER"
/ip firewall filter add chain=input protocol=udp dst-port=67 in-interface-list=LAN action=accept comment="VPN-FILTER"
/ip firewall filter add chain=input src-address-list=Lan protocol=icmp action=accept comment="VPN-FILTER"
/ip firewall filter add chain=input src-address-list=Lan protocol=tcp dst-port=8291,8080,2222 action=accept comment="VPN-FILTER"
/ip firewall filter add chain=input in-interface=ether10 protocol=icmp action=accept comment="VPN-FILTER"
/ip firewall filter add chain=input in-interface=ether10 protocol=tcp dst-port=8291,8080,2222 action=accept comment="VPN-FILTER"
/ip firewall filter add chain=input action=drop comment="VPN-FILTER"

/ip firewall filter add chain=forward connection-state=established,related action=accept comment="VPN-FILTER"
/ip firewall filter add chain=forward connection-state=invalid action=drop comment="VPN-FILTER"
/ip firewall filter add chain=forward src-address-list=Lan dst-address-list=Lan action=drop comment="VPN-FILTER"
/ip firewall filter add chain=forward src-address-list=Lan out-interface=ether10 action=drop comment="VPN-FILTER"
/ip firewall filter add chain=forward src-address-list=Lan out-interface-list=WAN action=accept comment="VPN-FILTER"
/ip firewall filter add chain=forward action=drop comment="VPN-FILTER"

# ==========================================
# 连接跟踪与安全加固
# ==========================================
/ip firewall connection tracking set udp-timeout=120s udp-stream-timeout=3m
/ip neighbor discovery-settings set discover-interface-list=LAN
/ip upnp set enabled=no
/tool mac-server set allowed-interface-list=none
/tool mac-server mac-winbox set allowed-interface-list=LAN
/tool romon set enabled=no
/tool bandwidth-server set enabled=no
/ipv6 settings set disable-ipv6=yes
/ip service set telnet disabled=yes
/ip service set ftp disabled=yes
/ip service set www disabled=no port=8080 address=0.0.0.0/0
/ip service set ssh disabled=no port=2222 address=0.0.0.0/0
/ip service set api disabled=yes
/ip service set api-ssl disabled=yes
/ip service set winbox disabled=no port=8291 address=0.0.0.0/0
/snmp set enabled=no
/ip cloud set update-time=no
/ip cloud set ddns-enabled=no
