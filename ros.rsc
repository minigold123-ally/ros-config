
/ip dhcp-client remove [find]
/ip dhcp-client add interface=ether10 add-default-route=yes use-peer-dns=no use-peer-ntp=no disabled=no comment="WAN DHCP Auto"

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

/ip dns static add name=ly1.nick998.cn address=218.3.17.17 ttl=1d comment="VPN domain local resolution"
/ip dns set servers=223.5.5.5,119.29.29.29 allow-remote-requests=no
/system ntp client set enabled=yes mode=unicast
/system ntp client servers add address=120.25.115.20
/system ntp client servers add address=203.107.6.88

/interface l2tp-client add name=vpn1 connect-to=218.3.17.17 user=4659608 password=z159159 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no comment="verified credentials"
/interface l2tp-client add name=vpn2 connect-to=218.3.17.17 user=qingchun password=qc2n.vipo9 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no
/interface l2tp-client add name=vpn3 connect-to=218.3.17.17 user=qingchun password=qc3n.vipo8 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no
/interface l2tp-client add name=vpn4 connect-to=218.3.17.17 user=qingchun password=qc4n.vipo7 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no
/interface l2tp-client add name=vpn5 connect-to=218.3.17.17 user=qingchun password=qc5n.vipo6 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no
/interface l2tp-client add name=vpn6 connect-to=218.3.17.17 user=qingchun password=qc6n.vipo5 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no
/interface l2tp-client add name=vpn7 connect-to=218.3.17.17 user=qingchun password=qc7n.vipo4 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no
/interface l2tp-client add name=vpn8 connect-to=218.3.17.17 user=qingchun password=qc8n.vipo3 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no
/interface l2tp-client add name=vpn9 connect-to=218.3.17.17 user=qingchun password=qc9n.vipo2 use-ipsec=no add-default-route=no keepalive-timeout=30 disabled=no

/interface list add name=WAN
/interface list add name=LAN
/interface list member add interface=ether10 list=WAN
:for i from=1 to=9 do={ /interface list member add interface=("vpn".$i) list=WAN }
:for i from=1 to=9 do={ /interface list member add interface=("ether".$i) list=LAN }

:for i from=1 to=9 do={ /routing table add name=("rout".$i) fib }
:for i from=1 to=9 do={ /ip route add dst-address=0.0.0.0/0 gateway=("vpn".$i) routing-table=("rout".$i) }

:for i from=1 to=9 do={ /ip firewall address-list add list=Lan address=("192.168.4".$i.".0/24") }
:for i from=1 to=9 do={ /ip firewall address-list add list=("IP_".$i) address=("192.168.4".$i.".0/24") }

:for i from=1 to=9 do={ /ip firewall mangle add chain=prerouting src-address-list=("IP_".$i) connection-mark=no-mark action=mark-connection new-connection-mark=("ut".$i) passthrough=yes }

:for i from=1 to=9 do={ /ip firewall mangle add chain=prerouting src-address-list=("IP_".$i) connection-mark=("ut".$i) action=mark-routing new-routing-mark=("rout".$i) passthrough=no }

/ip firewall mangle add chain=forward protocol=tcp tcp-flags=syn action=change-mss new-mss=clamp-to-pmtu passthrough=yes out-interface-list=WAN comment="tunnel MSS clamp"

/ip firewall nat add chain=srcnat out-interface-list=WAN ipsec-policy=out,none action=masquerade

/ip firewall filter add chain=input connection-state=established,related action=accept
/ip firewall filter add chain=input connection-state=invalid action=drop
/ip firewall filter add chain=input protocol=udp dst-port=67 in-interface-list=LAN action=accept comment="allow LAN DHCP request"
/ip firewall filter add chain=input src-address-list=Lan protocol=icmp action=accept comment="allow LAN ping"
/ip firewall filter add chain=input src-address-list=Lan protocol=tcp dst-port=8291,8080,2222 action=accept comment="allow LAN management"
/ip firewall filter add chain=input in-interface=ether10 protocol=icmp action=accept comment="allow upstream ping"
/ip firewall filter add chain=input in-interface=ether10 protocol=tcp dst-port=8291,8080,2222 action=accept comment="allow upstream management"
/ip firewall filter add chain=input action=drop comment="drop all other input"

/ip firewall filter add chain=forward connection-state=established,related action=accept
/ip firewall filter add chain=forward connection-state=invalid action=drop
/ip firewall filter add chain=forward src-address-list=Lan dst-address-list=Lan action=drop comment="isolate LAN segments"
/ip firewall filter add chain=forward src-address-list=Lan out-interface=ether10 action=drop comment="fail-close: no LAN to WAN"
/ip firewall filter add chain=forward src-address-list=Lan out-interface-list=WAN action=accept comment="allow LAN via VPN"
/ip firewall filter add chain=forward action=drop comment="drop all other forward"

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


