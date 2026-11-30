# ==========================================
# 云端核心配置 - 极客容错版 (每10分钟拉取)
# ==========================================

# 1. 自动清理旧规则 (带容错，防止删不掉导致中断)
:do { /routing table remove [find name~"rout"] } on-error={}
:do { /ip route remove [find comment="VPN-ROUTE"] } on-error={}
:do { /ip firewall mangle remove [find comment="VPN-MANGLE"] } on-error={}
:do { /ip firewall filter remove [find comment="VPN-FILTER"] } on-error={}
:do { /ip firewall address-list remove [find list~"IP_"] } on-error={}
:do { /ip firewall address-list remove [find list="Lan"] } on-error={}
:do { /ip dhcp-server remove [find name~"dhcp"] } on-error={}
:do { /ip pool remove [find name~"pool"] } on-error={}
:do { /ip address remove [find comment~"LAN"] } on-error={}

# 2. LAN 接口与 DHCP (带容错)
:for i from=1 to=9 do={ :do { /ip address add address=("192.168.4".$i.".254/24") interface=("ether".$i) comment=("LAN".$i) } on-error={} }
:for i from=1 to=9 do={ :do { 
    /ip pool add name=("pool".$i) ranges=("192.168.4".$i.".10-192.168.4".$i.".200") 
    /ip dhcp-server add name=("dhcp".$i) interface=("ether".$i) address-pool=("pool".$i) disabled=no 
    /ip dhcp-server network add address=("192.168.4".$i.".0/24") gateway=("192.168.4".$i.".254") dns-server=223.5.5.5,119.29.29.29 
} on-error={} }

# 3. 路由表与地址列表 (核心容错：哪怕VPN没连上，也绝不中断)
:for i from=1 to=9 do={ :do { /routing table add name=("rout".$i) fib } on-error={} }
:for i from=1 to=9 do={ :do { /ip route add dst-address=0.0.0.0/0 gateway=("vpn".$i) routing-table=("rout".$i) comment="VPN-ROUTE" } on-error={} }
:for i from=1 to=9 do={ :do { /ip firewall address-list add list=Lan address=("192.168.4".$i.".0/24") } on-error={} }
:for i from=1 to=9 do={ :do { /ip firewall address-list add list=("IP_".$i) address=("192.168.4".$i.".0/24") } on-error={} }

# 4. Mangle 分流打标与 MSS
:for i from=1 to=9 do={ :do { /ip firewall mangle add chain=prerouting src-address-list=("IP_".$i) connection-mark=no-mark action=mark-connection new-connection-mark=("ut".$i) passthrough=yes comment="VPN-MANGLE" } on-error={} }
:for i from=1 to=9 do={ :do { /ip firewall mangle add chain=prerouting src-address-list=("IP_".$i) connection-mark=("ut".$i) action=mark-routing new-routing-mark=("rout".$i) passthrough=no comment="VPN-MANGLE" } on-error={} }
:do { /ip firewall mangle add chain=forward protocol=tcp tcp-flags=syn action=change-mss new-mss=clamp-to-pmtu passthrough=yes out-interface-list=WAN comment="VPN-MANGLE" } on-error={}

# 5. NAT 伪装与核心防火墙规则 (Fail-Close)
:do { /ip firewall nat remove [find comment="VPN-NAT"] } on-error={}
:do { /ip firewall nat add chain=srcnat out-interface-list=WAN ipsec-policy=out,none action=masquerade comment="VPN-NAT" } on-error={}

:do { /ip firewall filter add chain=input connection-state=established,related action=accept comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=input connection-state=invalid action=drop comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=input protocol=udp dst-port=67 in-interface-list=LAN action=accept comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=input src-address-list=Lan protocol=icmp action=accept comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=input src-address-list=Lan protocol=tcp dst-port=8291,8080,2222 action=accept comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=input in-interface=ether10 protocol=icmp action=accept comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=input in-interface=ether10 protocol=tcp dst-port=8291,8080,2222 action=accept comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=input action=drop comment="VPN-FILTER" } on-error={}

:do { /ip firewall filter add chain=forward connection-state=established,related action=accept comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=forward connection-state=invalid action=drop comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=forward src-address-list=Lan dst-address-list=Lan action=drop comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=forward src-address-list=Lan out-interface=ether10 action=drop comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=forward src-address-list=Lan out-interface-list=WAN action=accept comment="VPN-FILTER" } on-error={}
:do { /ip firewall filter add chain=forward action=drop comment="VPN-FILTER" } on-error={}

:log info "Cloud Auth OK"
