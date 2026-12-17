# Caddy v2 下载与服务安装

_download_caddy_file() {
	caddy_tmp="/tmp/install_caddy/"
	caddy_tmp_file="/tmp/install_caddy/caddy.tar.gz"
	[[ -d $caddy_tmp ]] && rm -rf "$caddy_tmp"
	if [[ ! ${caddy_arch} ]]; then
		echo -e "$red 获取 Caddy 下载参数失败！$none" && exit 1
	fi
	# 动态获取 Caddy v2 最新稳定版，GitHub API 异常或限流时回退到已知稳定版本
	local caddy_ver caddy_ver_num
	caddy_ver="$(curl -sL --max-time 10 "https://api.github.com/repos/caddyserver/caddy/releases/latest" | grep -m1 '"tag_name"' | cut -d\" -f4 || true)"
	if [[ ! "$caddy_ver" =~ ^v2\.[0-9]+\.[0-9]+$ ]]; then
		caddy_ver="v2.11.9"
	fi
	caddy_ver_num="${caddy_ver#v}"
	local caddy_download_link="https://github.com/caddyserver/caddy/releases/download/${caddy_ver}/caddy_${caddy_ver_num}_linux_${caddy_arch}.tar.gz"

	mkdir -p "$caddy_tmp"

	if ! wget --no-check-certificate -O "$caddy_tmp_file" "$caddy_download_link"; then
		rm -rf "$caddy_tmp"
		echo -e "$red 下载 Caddy 失败！$none" && exit 1
	fi

	if ! tar zxf "$caddy_tmp_file" -C "$caddy_tmp"; then
		rm -rf "$caddy_tmp"
		echo -e "$red 解压 Caddy 失败！$none" && exit 1
	fi
	cp -f "${caddy_tmp}caddy" "$(dirname "$_caddy_bin")/"
	rm -rf "$caddy_tmp"

	if [[ ! -f "$_caddy_bin" ]]; then
		echo -e "$red 安装 Caddy 出错！$none" && exit 1
	fi
}

_install_caddy_service() {
	if [[ $systemd ]]; then
		mkdir -p "$(dirname "$_caddy_service")"
		cat >"$_caddy_service" <<-'EOF'
#https://github.com/caddyserver/dist/blob/master/init/caddy.service
[Unit]
Description=Caddy
Documentation=https://caddyserver.com/docs/
After=network.target network-online.target
Requires=network-online.target

[Service]
Type=notify
User=root
Group=root
ExecStart=/usr/local/bin/caddy run --environ --config /etc/caddy/Caddyfile
ExecReload=/usr/local/bin/caddy reload --config /etc/caddy/Caddyfile
TimeoutStopSec=5s
LimitNOFILE=1048576
LimitNPROC=512
PrivateTmp=true
ProtectSystem=full

[Install]
WantedBy=multi-user.target
EOF
		systemctl enable caddy
	else
		cp -f "${caddy_tmp}init/linux-sysvinit/caddy" /etc/init.d/caddy
		sed -i "s/www-data/root/g" /etc/init.d/caddy
		chmod +x /etc/init.d/caddy
		update-rc.d -f caddy defaults
	fi

	mkdir -p "$_caddy_dir" "$_caddy_ssl_dir" "${_caddy_dir}/sites"
}
