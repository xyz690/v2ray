# 传输协议声明式数据表与查询函数
# 编号 1-33 属于对外兼容契约（go.sh / onestep.sh 依赖序号），仅可在末尾追加，禁止重排
# 字段格式: 显示名|服务端模板|客户端模板|网络协议(net)|伪装类型(header)|伪装host|标记(tls/dyn)

_transport_table=(
	"TCP|tcp|tcp|tcp|none||"
	"TCP_HTTP|http|http|tcp|http|www.baidu.com|"
	"WebSocket|ws|ws|ws|none||"
	"WebSocket + TLS|ws_tls|ws_tls|ws|none||tls"
	"HTTP/2|h2|h2|h2|none||tls"
	"mKCP|kcp|kcp|kcp|none||"
	"mKCP_utp|kcp|kcp|kcp|utp||"
	"mKCP_srtp|kcp|kcp|kcp|srtp||"
	"mKCP_wechat-video|kcp|kcp|kcp|wechat-video||"
	"mKCP_dtls|kcp|kcp|kcp|dtls||"
	"mKCP_wireguard|kcp|kcp|kcp|wireguard||"
	"QUIC|quic|quic|quic|none||"
	"QUIC_utp|quic|quic|quic|utp||"
	"QUIC_srtp|quic|quic|quic|srtp||"
	"QUIC_wechat-video|quic|quic|quic|wechat-video||"
	"QUIC_dtls|quic|quic|quic|dtls||"
	"QUIC_wireguard|quic|quic|quic|wireguard||"
	"TCP_dynamicPort|dynamic/tcp|tcp|tcp|none||dyn"
	"TCP_HTTP_dynamicPort|dynamic/http|http|tcp|http|www.baidu.com|dyn"
	"WebSocket_dynamicPort|dynamic/ws|ws|ws|none||dyn"
	"mKCP_dynamicPort|dynamic/kcp|kcp|kcp|none||dyn"
	"mKCP_utp_dynamicPort|dynamic/kcp|kcp|kcp|utp||dyn"
	"mKCP_srtp_dynamicPort|dynamic/kcp|kcp|kcp|srtp||dyn"
	"mKCP_wechat-video_dynamicPort|dynamic/kcp|kcp|kcp|wechat-video||dyn"
	"mKCP_dtls_dynamicPort|dynamic/kcp|kcp|kcp|dtls||dyn"
	"mKCP_wireguard_dynamicPort|dynamic/kcp|kcp|kcp|wireguard||dyn"
	"QUIC_dynamicPort|dynamic/quic|quic|quic|none||dyn"
	"QUIC_utp_dynamicPort|dynamic/quic|quic|quic|utp||dyn"
	"QUIC_srtp_dynamicPort|dynamic/quic|quic|quic|srtp||dyn"
	"QUIC_wechat-video_dynamicPort|dynamic/quic|quic|quic|wechat-video||dyn"
	"QUIC_dtls_dynamicPort|dynamic/quic|quic|quic|dtls||dyn"
	"QUIC_wireguard_dynamicPort|dynamic/quic|quic|quic|wireguard||dyn"
	"VLESS_WebSocket_TLS|vless_ws|vless_ws_tls|ws|none||tls"
)

# 派生菜单显示名数组（保持与历史全局变量 transport 完全一致）
transport=()
for _row in "${_transport_table[@]}"; do
	transport+=("${_row%%|*}")
done
unset _row

# 读取第 $1 项协议（1-based）的第 $2 列字段（1-7）
_transport_field() {
	local id=${1:-0} col=${2:-1}
	[[ "$id" =~ ^[0-9]+$ ]] || return 1
	((id >= 1 && id <= ${#_transport_table[@]})) || return 1
	local row="${_transport_table[$((id - 1))]}"
	local fields
	IFS='|' read -r -a fields <<<"${row}|"
	printf '%s' "${fields[$((col - 1))]:-}"
}

transport_name() { _transport_field "$1" 1; }
transport_server_tpl() { _transport_field "$1" 2; }
transport_client_tpl() { _transport_field "$1" 3; }
transport_net() { _transport_field "$1" 4; }
transport_header() { _transport_field "$1" 5; }
transport_host() { _transport_field "$1" 6; }

# 判断传输协议编号是否启用 TLS
transport_is_tls() {
	[[ "$(_transport_field "${1:-0}" 7 2>/dev/null)" == *tls* ]]
}

# 判断传输协议编号是否启用动态端口
transport_is_dynamic() {
	[[ "$(_transport_field "${1:-0}" 7 2>/dev/null)" == *dyn* ]]
}
