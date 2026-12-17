# 传输协议清单与判定函数
# 编号 1-33 属于对外兼容契约（go.sh / onestep.sh 依赖序号），仅可在末尾追加，禁止重排

transport=(
	TCP
	TCP_HTTP
	WebSocket
	"WebSocket + TLS"
	HTTP/2
	mKCP
	mKCP_utp
	mKCP_srtp
	mKCP_wechat-video
	mKCP_dtls
	mKCP_wireguard
	QUIC
	QUIC_utp
	QUIC_srtp
	QUIC_wechat-video
	QUIC_dtls
	QUIC_wireguard
	TCP_dynamicPort
	TCP_HTTP_dynamicPort
	WebSocket_dynamicPort
	mKCP_dynamicPort
	mKCP_utp_dynamicPort
	mKCP_srtp_dynamicPort
	mKCP_wechat-video_dynamicPort
	mKCP_dtls_dynamicPort
	mKCP_wireguard_dynamicPort
	QUIC_dynamicPort
	QUIC_utp_dynamicPort
	QUIC_srtp_dynamicPort
	QUIC_wechat-video_dynamicPort
	QUIC_dtls_dynamicPort
	QUIC_wireguard_dynamicPort
	VLESS_WebSocket_TLS
)

# 判断传输协议编号是否启用 TLS（WebSocket+TLS / HTTP/2 / VLESS_WebSocket_TLS）
transport_is_tls() {
	case "${1:-}" in
	4 | 5 | 33) return 0 ;;
	*) return 1 ;;
	esac
}

# 判断传输协议编号是否启用动态端口（18-32）
transport_is_dynamic() {
	local id=${1:-0}
	[[ "$id" =~ ^[0-9]+$ ]] && ((id >= 18 && id <= 32))
}
