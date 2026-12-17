# 集中定义路径与内置常量（被 source 时无任何副作用）
# V2RAY_PREFIX 仅用于测试沙箱隔离，线上默认为空，路径与历史版本保持 100% 一致

_prefix="${V2RAY_PREFIX:-}"

_repo_dir="${_prefix}/etc/v2ray/233boy/v2ray"
_src_dir="${_repo_dir}/src"
_config_dir="${_repo_dir}/config"
_tools_dir="${_repo_dir}/tools"

v2ray_dir="${_prefix}/etc/v2ray"
v2ray_server_config="${v2ray_dir}/config.json"
v2ray_client_config="${v2ray_dir}/233blog_v2ray_config.json"
backup="${v2ray_dir}/233blog_v2ray_backup.conf"
backup_legacy="${v2ray_dir}/233blog_v2ray_backup.txt"
_vmess_qr_file="${v2ray_dir}/vmess_qr.json"
_v2ray_custom_dir="${v2ray_dir}/custom"
_v2ray_firewall_state="${v2ray_dir}/.firewall_ports"
_v2ray_log_dir="${_prefix}/var/log/v2ray"

_v2ray_sh="${_prefix}/usr/local/sbin/v2ray"
_v2ray_bin_dir="${_prefix}/usr/bin/v2ray"
_v2ray_bin="${_v2ray_bin_dir}/v2ray"
_v2ray_service="${_prefix}/lib/systemd/system/v2ray.service"

_caddy_bin="${_prefix}/usr/local/bin/caddy"
_caddy_dir="${_prefix}/etc/caddy"
_caddy_file="${_caddy_dir}/Caddyfile"
_caddy_ssl_dir="${_prefix}/etc/ssl/caddy"
_caddy_service="${_prefix}/lib/systemd/system/caddy.service"

# 历史模板中的占位 UUID，保留供向后兼容
old_id="e55c8d17-2cf3-b21a-bcf1-eeacb011ed79"

# Shadowsocks 支持的加密方式（顺序与菜单编号 1-3 绑定）
ciphers=(
	aes-128-gcm
	aes-256-gcm
	chacha20-ietf-poly1305
)
