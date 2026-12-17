# 跨防火墙自动检测与按需端口放行模块（被 source 时无任何副作用）
# 设计原则：
#   1. 绝不粗暴关闭系统防火墙（防止本机未鉴权服务如 wireproxy 暴露公网）
#   2. 绝不强行开启未启用的防火墙（防止非 22 端口 SSH 被锁死）
#   3. 仅针对当前生效的防火墙放行 V2Ray/Caddy/SS/Socks 实际需要的对外端口，
#      并追踪脚本自行放行的端口，变更或卸载时自动回收且不误删用户原有规则

# 查找原生 nftables 中生效的入站过滤链（排除 iptables-nft 生成的 ip/ip6 filter INPUT）
# 输出: "<family> <table> <chain>"（若无原生拦截链则输出空并返回 1）
_firewall_nft_input_chain() {
	command -v nft >/dev/null 2>&1 || return 1
	local ruleset chain_info
	ruleset="$(LC_ALL=C nft list ruleset 2>/dev/null || true)"
	[[ -n "$ruleset" ]] || return 1

	chain_info="$(printf '%s\n' "$ruleset" | awk '
		function count_char(str, ch,    tmp) {
			tmp = str
			return gsub(ch, "", tmp)
		}
		BEGIN {
			depth = 0
			cur_family = ""
			cur_table = ""
			cur_chain = ""
			is_input = 0
			is_blocking = 0
		}
		{
			line = $0
			opens = count_char(line, "\\{")
			closes = count_char(line, "\\}")

			if (depth == 0 && match(line, /^[[:space:]]*table[[:space:]]+([a-z0-9]+)[[:space:]]+([A-Za-z0-9_.-]+)[[:space:]]*\{/)) {
				split(line, parts, /[[:space:]]+/)
				# 兼容前导空白导致的字段偏移
				idx = (parts[1] == "") ? 2 : 1
				cur_family = parts[idx + 1]
				cur_table = parts[idx + 2]
			} else if (depth == 1 && match(line, /^[[:space:]]*chain[[:space:]]+([A-Za-z0-9_.-]+)[[:space:]]*\{/)) {
				split(line, parts, /[[:space:]]+/)
				idx = (parts[1] == "") ? 2 : 1
				cur_chain = parts[idx + 1]
				is_input = 0
				is_blocking = 0
			}

			if (depth >= 2 && cur_chain != "") {
				if (line ~ /type[[:space:]]+filter[[:space:]]+hook[[:space:]]+input/) {
					is_input = 1
				}
				if (line ~ /policy[[:space:]]+drop/ || line ~ /(^|[[:space:]])(drop|reject)([[:space:];]|$)/) {
					is_blocking = 1
				}
			}

			prev_depth = depth
			depth = depth + opens - closes
			if (depth < 0) depth = 0

			if (prev_depth >= 2 && depth == 1 && cur_chain != "") {
				is_ipt_nft = ((cur_family == "ip" || cur_family == "ip6") && cur_table == "filter" && cur_chain == "INPUT")
				if (is_input && is_blocking && !is_ipt_nft) {
					printf "%s %s %s\n", cur_family, cur_table, cur_chain
					exit 0
				}
				cur_chain = ""
				is_input = 0
				is_blocking = 0
			} else if (depth == 0) {
				cur_family = ""
				cur_table = ""
				cur_chain = ""
			}
		}
	')"

	[[ -n "$chain_info" ]] || return 1
	printf '%s\n' "$chain_info"
	return 0
}

# 检测指定 iptables 命令（iptables / ip6tables）的 INPUT 链是否处于拦截模式
# 参数: $1 命令名（iptables 或 ip6tables）
# 返回: 0 处于拦截模式 / 1 未启用或默认放行且无 DROP/REJECT 规则
_firewall_iptables_family_active() {
	local ipt_cmd=$1
	command -v "$ipt_cmd" >/dev/null 2>&1 || return 1
	local rules
	rules="$(LC_ALL=C "$ipt_cmd" -S INPUT 2>/dev/null || true)"
	[[ -n "$rules" ]] || return 1
	printf '%s\n' "$rules" | grep -qE '(^-P INPUT (DROP|REJECT)|-j (DROP|REJECT)([[:space:]]|$))'
}

# 自动检测当前生效的系统防火墙类型
# 输出: firewalld | ufw | nftables | iptables | none
firewall_detect() {
	if command -v firewall-cmd >/dev/null 2>&1 && LC_ALL=C firewall-cmd --state >/dev/null 2>&1; then
		printf 'firewalld\n'
		return 0
	fi

	if command -v ufw >/dev/null 2>&1 && LC_ALL=C ufw status 2>/dev/null | grep -qiE '^Status:[[:space:]]*active'; then
		printf 'ufw\n'
		return 0
	fi

	if _firewall_nft_input_chain >/dev/null 2>&1; then
		printf 'nftables\n'
		return 0
	fi

	if _firewall_iptables_family_active iptables || _firewall_iptables_family_active ip6tables; then
		printf 'iptables\n'
		return 0
	fi

	printf 'none\n'
	return 0
}

# 根据当前全局配置变量，收集所有需要对外放行的端口规格（每行一条，格式: port/proto 或 start-end/proto）
# 依赖变量: v2ray_transport, v2ray_port, v2ray_dynamicPort_start, v2ray_dynamicPort_end,
#           shadowsocks, ssport, socks, socks_port
firewall_collect_ports() {
	local specs=()
	local net proto

	if transport_is_tls "${v2ray_transport:-}"; then
		# TLS 模式（4/5/33）中 V2Ray 仅监听 127.0.0.1，公网流量由 Caddy/Nginx 在 80/443 终结
		specs+=("80/tcp" "443/tcp" "443/udp")
	elif is_valid_port "${v2ray_port:-}"; then
		net="$(transport_net "${v2ray_transport:-1}")"
		case "$net" in
		kcp | quic) proto="udp" ;;
		*) proto="tcp" ;;
		esac
		specs+=("${v2ray_port}/${proto}")

		if transport_is_dynamic "${v2ray_transport:-}" &&
			is_valid_port "${v2ray_dynamicPort_start:-}" &&
			is_valid_port "${v2ray_dynamicPort_end:-}" &&
			((v2ray_dynamicPort_start < v2ray_dynamicPort_end)); then
			specs+=("${v2ray_dynamicPort_start}-${v2ray_dynamicPort_end}/${proto}")
		fi
	fi

	if [[ -n "${shadowsocks:-}" ]] && is_valid_port "${ssport:-}"; then
		specs+=("${ssport}/tcp" "${ssport}/udp")
	fi

	if [[ -n "${socks:-}" ]] && is_valid_port "${socks_port:-}"; then
		specs+=("${socks_port}/tcp" "${socks_port}/udp")
	fi

	if ((${#specs[@]} > 0)); then
		printf '%s\n' "${specs[@]}" | awk '!seen[$0]++'
	fi
}

# 判断单个端口规格是否已在指定防火墙中对外放行
# 参数: $1 backend  $2 spec (如 443/tcp 或 10000-20000/udp)
# 返回: 0 已放行 / 1 未放行
_firewall_has_port() {
	local backend=$1 spec=$2
	local port="${spec%/*}" proto="${spec#*/}"

	case "$backend" in
	firewalld)
		if LC_ALL=C firewall-cmd --permanent --query-port="$spec" >/dev/null 2>&1; then
			return 0
		fi
		# 兼容已通过 service=http / https 放行 80/tcp、443/tcp 的场景
		if [[ "$spec" == "80/tcp" ]] && LC_ALL=C firewall-cmd --permanent --query-service=http >/dev/null 2>&1; then
			return 0
		fi
		if [[ "$spec" == "443/tcp" ]] && LC_ALL=C firewall-cmd --permanent --query-service=https >/dev/null 2>&1; then
			return 0
		fi
		return 1
		;;
	ufw)
		local ufw_port="${port//-/:}"
		local status_out
		status_out="$(LC_ALL=C ufw status 2>/dev/null || true)"
		printf '%s\n' "$status_out" | grep -qE "^(${ufw_port}/${proto}|${ufw_port})([[:space:]]+\(v6\))?[[:space:]]+ALLOW([[:space:]]+IN)?[[:space:]]+Anywhere"
		;;
	nftables)
		local chain_info family table chain chain_out
		chain_info="$(_firewall_nft_input_chain)" || return 1
		read -r family table chain <<<"$chain_info"
		chain_out="$(LC_ALL=C nft -a list chain "$family" "$table" "$chain" 2>/dev/null || true)"
		if printf '%s\n' "$chain_out" | grep -Fq "comment \"v2ray:${spec}\""; then
			return 0
		fi
		printf '%s\n' "$chain_out" | grep -qE "^[[:space:]]*${proto}[[:space:]]+dport[[:space:]]+${port}[[:space:]]+accept([[:space:]]|$)"
		;;
	iptables)
		local ipt_port="${port//-/:}"
		local active_any=0
		local ipt_cmd rules
		for ipt_cmd in iptables ip6tables; do
			_firewall_iptables_family_active "$ipt_cmd" || continue
			active_any=1
			if LC_ALL=C "$ipt_cmd" -C INPUT -p "$proto" --dport "$ipt_port" -m comment --comment "v2ray-managed" -j ACCEPT >/dev/null 2>&1; then
				continue
			fi
			if LC_ALL=C "$ipt_cmd" -C INPUT -p "$proto" --dport "$ipt_port" -j ACCEPT >/dev/null 2>&1; then
				continue
			fi
			rules="$(LC_ALL=C "$ipt_cmd" -S INPUT 2>/dev/null || true)"
			if printf '%s\n' "$rules" | grep -qE "^-A INPUT .* -p ${proto} .*--dport ${ipt_port}([[:space:]]|$).*-j ACCEPT([[:space:]]|$)"; then
				continue
			fi
			return 1
		done
		((active_any == 1))
		;;
	*)
		return 1
		;;
	esac
}

# 在指定防火墙中放行单个端口规格（幂等，未执行批量 reload/save）
# 参数: $1 backend  $2 spec
# 返回: 0 成功 / 非 0 失败
_firewall_open_port() {
	local backend=$1 spec=$2
	local port="${spec%/*}" proto="${spec#*/}"

	case "$backend" in
	firewalld)
		LC_ALL=C firewall-cmd --permanent --add-port="$spec" >/dev/null 2>&1
		;;
	ufw)
		local ufw_spec="${port//-/:}/${proto}"
		# 优先附加注释便于管理员识别；旧版 ufw 不支持 comment 时自动回退
		LC_ALL=C ufw allow "$ufw_spec" comment "v2ray" >/dev/null 2>&1 ||
			LC_ALL=C ufw allow "$ufw_spec" >/dev/null 2>&1
		;;
	nftables)
		local chain_info family table chain
		chain_info="$(_firewall_nft_input_chain)" || return 1
		read -r family table chain <<<"$chain_info"
		if _firewall_has_port nftables "$spec"; then
			return 0
		fi
		# 插入链首以优先于尾部的 drop/reject 规则，并附带独立 comment 标记便于后续精准回收
		LC_ALL=C nft insert rule "$family" "$table" "$chain" "$proto" dport "$port" accept comment "\"v2ray:${spec}\"" >/dev/null 2>&1
		;;
	iptables)
		local ipt_port="${port//-/:}"
		local ipt_cmd ok=0
		for ipt_cmd in iptables ip6tables; do
			_firewall_iptables_family_active "$ipt_cmd" || continue
			if LC_ALL=C "$ipt_cmd" -C INPUT -p "$proto" --dport "$ipt_port" -m comment --comment "v2ray-managed" -j ACCEPT >/dev/null 2>&1 ||
				LC_ALL=C "$ipt_cmd" -C INPUT -p "$proto" --dport "$ipt_port" -j ACCEPT >/dev/null 2>&1; then
				continue
			fi
			# 使用 -I INPUT 插到链首，确保位于 Oracle Cloud 等发行版默认尾部 REJECT 规则之前
			if ! LC_ALL=C "$ipt_cmd" -I INPUT -p "$proto" --dport "$ipt_port" -m comment --comment "v2ray-managed" -j ACCEPT >/dev/null 2>&1; then
				LC_ALL=C "$ipt_cmd" -I INPUT -p "$proto" --dport "$ipt_port" -j ACCEPT >/dev/null 2>&1 || ok=1
			fi
		done
		return "$ok"
		;;
	*)
		return 0
		;;
	esac
}

# 在指定防火墙中关闭由脚本放行的单个端口规格（未执行批量 reload/save）
# 参数: $1 backend  $2 spec
_firewall_close_port() {
	local backend=$1 spec=$2
	local port="${spec%/*}" proto="${spec#*/}"

	case "$backend" in
	firewalld)
		LC_ALL=C firewall-cmd --permanent --remove-port="$spec" >/dev/null 2>&1 || true
		;;
	ufw)
		local ufw_spec="${port//-/:}/${proto}"
		LC_ALL=C ufw delete allow "$ufw_spec" </dev/null >/dev/null 2>&1 || true
		;;
	nftables)
		local chain_info family table chain handles h
		chain_info="$(_firewall_nft_input_chain)" || return 0
		read -r family table chain <<<"$chain_info"
		# 仅删除带有本脚本 comment 标记的规则，避免误删用户自定义规则
		handles="$(LC_ALL=C nft -a list chain "$family" "$table" "$chain" 2>/dev/null |
			grep -F "comment \"v2ray:${spec}\"" |
			awk '{for (i = 1; i <= NF; i++) if ($i == "handle" && (i + 1) <= NF) print $(i + 1)}' || true)"
		for h in $handles; do
			LC_ALL=C nft delete rule "$family" "$table" "$chain" handle "$h" >/dev/null 2>&1 || true
		done
		;;
	iptables)
		local ipt_port="${port//-/:}"
		local ipt_cmd
		for ipt_cmd in iptables ip6tables; do
			command -v "$ipt_cmd" >/dev/null 2>&1 || continue
			# 优先精确删除带 v2ray-managed 注释的规则；仅在缺少 comment 模块时才回退删除无注释规则，避免误删用户已有规则
			if LC_ALL=C "$ipt_cmd" -m comment --help >/dev/null 2>&1; then
				while LC_ALL=C "$ipt_cmd" -D INPUT -p "$proto" --dport "$ipt_port" -m comment --comment "v2ray-managed" -j ACCEPT >/dev/null 2>&1; do
					:
				done
			else
				while LC_ALL=C "$ipt_cmd" -D INPUT -p "$proto" --dport "$ipt_port" -j ACCEPT >/dev/null 2>&1; do
					:
				done
			fi
		done
		;;
	esac
}

# 批量规则变更后使配置生效并尽可能持久化
# 参数: $1 backend
_firewall_commit() {
	local backend=$1
	local pfx="${_prefix:-}"

	case "$backend" in
	firewalld)
		LC_ALL=C firewall-cmd --reload >/dev/null 2>&1 || true
		;;
	iptables)
		if command -v netfilter-persistent >/dev/null 2>&1; then
			LC_ALL=C netfilter-persistent save >/dev/null 2>&1 || true
		else
			if command -v iptables-save >/dev/null 2>&1; then
				if [[ -d "${pfx}/etc/iptables" ]]; then
					iptables-save >"${pfx}/etc/iptables/rules.v4" 2>/dev/null || true
				elif [[ -f "${pfx}/etc/sysconfig/iptables" ]]; then
					iptables-save >"${pfx}/etc/sysconfig/iptables" 2>/dev/null || true
				fi
			fi
			if command -v ip6tables-save >/dev/null 2>&1; then
				if [[ -d "${pfx}/etc/iptables" ]]; then
					ip6tables-save >"${pfx}/etc/iptables/rules.v6" 2>/dev/null || true
				elif [[ -f "${pfx}/etc/sysconfig/ip6tables" ]]; then
					ip6tables-save >"${pfx}/etc/sysconfig/ip6tables" 2>/dev/null || true
				fi
			fi
		fi
		;;
	esac
}

# 判断元素是否在列表中（内部辅助函数）
_firewall_in_list() {
	local needle=$1
	shift
	local item
	for item in "$@"; do
		[[ "$item" == "$needle" ]] && return 0
	done
	return 1
}

# 读取脚本已托管放行的端口状态文件
_firewall_read_state() {
	local state_file="${_v2ray_firewall_state:-${v2ray_dir:-/etc/v2ray}/.firewall_ports}"
	[[ -f "$state_file" ]] || return 0
	grep -E '^[0-9]+(-[0-9]+)?/(tcp|udp)$' "$state_file" 2>/dev/null || true
}

# 写入脚本已托管放行的端口状态文件
_firewall_write_state() {
	local state_file="${_v2ray_firewall_state:-${v2ray_dir:-/etc/v2ray}/.firewall_ports}"
	local state_dir
	state_dir="$(dirname "$state_file")"
	[[ -d "$state_dir" ]] || mkdir -p "$state_dir" 2>/dev/null || return 0
	if (($# == 0)); then
		rm -f "$state_file"
		return 0
	fi
	printf '%s\n' "$@" | awk '!seen[$0]++' >"$state_file"
}

# 同步当前配置所需端口到系统防火墙（放行新增端口，回收脚本已托管的过期端口）
# 参数: 可选 --quiet（静默模式，不向标准输出打印摘要）
firewall_sync() {
	local quiet=0
	[[ "${1:-}" == "--quiet" ]] && quiet=1

	local backend
	backend="$(firewall_detect)"

	local desired=() prev_owned=() new_owned=() failed=()
	local line spec changed=0

	while IFS= read -r line; do
		[[ -n "$line" ]] && desired+=("$line")
	done < <(firewall_collect_ports)

	_firewall_last_backend="$backend"
	_firewall_last_ports="${desired[*]:-}"
	_firewall_last_failed=""

	if [[ "$backend" == "none" ]]; then
		((quiet == 0)) && firewall_print_summary
		return 0
	fi

	while IFS= read -r line; do
		[[ -n "$line" ]] && prev_owned+=("$line")
	done < <(_firewall_read_state)

	# 1. 放行所需端口；若端口原本已由用户放行且不在脚本托管列表，则不接管所有权，避免后续误删
	for spec in "${desired[@]}"; do
		if _firewall_in_list "$spec" "${prev_owned[@]}"; then
			if ! _firewall_has_port "$backend" "$spec"; then
				if _firewall_open_port "$backend" "$spec"; then
					changed=1
				else
					failed+=("$spec")
				fi
			fi
			new_owned+=("$spec")
		elif _firewall_has_port "$backend" "$spec"; then
			# 用户原有规则已放行该端口，保持现状不纳入脚本托管
			continue
		else
			if _firewall_open_port "$backend" "$spec"; then
				new_owned+=("$spec")
				changed=1
			else
				failed+=("$spec")
			fi
		fi
	done

	# 2. 回收脚本此前放行、但当前配置不再需要的旧端口
	for spec in "${prev_owned[@]}"; do
		if ! _firewall_in_list "$spec" "${desired[@]}"; then
			_firewall_close_port "$backend" "$spec"
			changed=1
		fi
	done

	if ((changed == 1)); then
		_firewall_commit "$backend"
	fi

	_firewall_write_state "${new_owned[@]}"
	_firewall_last_failed="${failed[*]:-}"

	((quiet == 0)) && firewall_print_summary
	return 0
}

# 打印防火墙检测与端口放行摘要（供安装完成与 v2ray firewall 命令展示）
firewall_print_summary() {
	local backend="${_firewall_last_backend:-$(firewall_detect)}"
	local ports="${_firewall_last_ports:-}"
	local failed_ports="${_firewall_last_failed:-}"

	if [[ -z "$ports" ]]; then
		ports="$(firewall_collect_ports | tr '\n' ' ' | sed 's/[[:space:]]*$//')"
	fi

	echo
	if [[ "$backend" == "none" ]]; then
		echo -e " ${yellow}防火墙状态:${none} 未检测到启用的系统防火墙，未改动系统防火墙配置"
		if [[ -n "$ports" ]]; then
			echo -e " ${yellow}当前所需端口:${none} ${cyan}${ports}${none}"
		fi
		echo -e " 提示: 若使用云服务商安全组（如 AWS / 阿里云 / 腾讯云 / Oracle Cloud），请在控制台手动放行上述端口。"
	else
		echo -e " ${green}防火墙状态:${none} 检测到 ${cyan}${backend}${none}，已保持防火墙开启并按需放行端口"
		if [[ -n "$ports" ]]; then
			echo -e " ${green}已放行端口:${none} ${cyan}${ports}${none}"
		fi
		if [[ -n "$failed_ports" ]]; then
			echo -e " ${red}放行失败端口:${none} ${yellow}${failed_ports}${none}（请检查权限或手动放行）"
		fi
		if [[ "$backend" == "nftables" ]]; then
			echo -e " ${yellow}提示:${none} nftables 规则已实时生效；如需重启持久化，请确认 /etc/nftables.conf 已包含上述端口。"
		fi
		echo -e " 提示: 若云服务商同时启用了安全组，请同步在控制台放行上述端口。"
	fi
	echo
}

# 卸载时回收由本脚本托管放行的防火墙端口
# 参数: 可选 --keep-caddy（保留 Caddy 时不关闭 80/tcp、443/tcp、443/udp）
firewall_cleanup() {
	local keep_caddy=0
	[[ "${1:-}" == "--keep-caddy" ]] && keep_caddy=1

	local backend
	backend="$(firewall_detect)"
	local prev_owned=() remaining=() line spec changed=0

	while IFS= read -r line; do
		[[ -n "$line" ]] && prev_owned+=("$line")
	done < <(_firewall_read_state)

	if ((${#prev_owned[@]} == 0)); then
		return 0
	fi

	if [[ "$backend" == "none" ]]; then
		_firewall_write_state
		return 0
	fi

	for spec in "${prev_owned[@]}"; do
		if ((keep_caddy == 1)) && [[ "$spec" == "80/tcp" || "$spec" == "443/tcp" || "$spec" == "443/udp" ]]; then
			remaining+=("$spec")
			continue
		fi
		_firewall_close_port "$backend" "$spec"
		changed=1
	done

	if ((changed == 1)); then
		_firewall_commit "$backend"
	fi
	_firewall_write_state "${remaining[@]}"
}
