#!/bin/sh

# part2_functions.sh - Part.2 歌词展示函数库
# 功能：实现歌曲歌词的终端显示效果，包括歌词解析、样式应用、视觉效果

# ========== 全局变量 ==========
PART2_START_TIME=""
PART2_RES_WIDTH=0
PART2_RES_HEIGHT=0
PART2_RES_TOP_MARGIN=0
PART2_RES_LEFT_MARGIN_HALF=0

# 颜色定义
PART2_RESET=""
PART2_WHITE_BOLD=""
PART2_CYAN_BOLD=""
PART2_RED=""
PART2_GREEN=""
PART2_YELLOW=""
PART2_RED_BG_BLACK_TEXT=""

# ========== 初始化函数 ==========

# 初始化Part2显示环境
part2_init() {
    # 接收Part0传递的分辨率参数
    PART2_RES_WIDTH="$1"
    PART2_RES_HEIGHT="$2"
    PART2_RES_TOP_MARGIN="$3"
    PART2_RES_LEFT_MARGIN_HALF="$4"
    
    # 初始化 Part2 颜色系统
    PART2_RESET=$'\033[0m'
    PART2_WHITE_BOLD=$'\033[1;37m'           # 白色加粗
    PART2_CYAN_BOLD=$'\033[1;36m'             # 青色加粗
    PART2_RED=$'\033[31m'                     # 红色
    PART2_GREEN=$'\033[32m'                   # 绿色
    PART2_YELLOW=$'\033[33m'                  # 黄色
    PART2_RED_BG_BLACK_TEXT=$'\033[41;30m'    # 红色背景黑色文字
    
    # 清空显示区域
    part2_clear_display_area
    
    # 记录开始时间
    PART2_START_TIME=$(date +%s.%N)
    
    # 隐藏光标
    printf "\033[?25l"
}

# 清空显示区域
part2_clear_display_area() {
    # 重置滚动区域
    printf "\033[r"
    
    # 清空整个显示区域
    local row=$((PART2_RES_TOP_MARGIN + 1))
    local end_row=$((PART2_RES_TOP_MARGIN + PART2_RES_HEIGHT))
    
    while [ $row -le $end_row ]; do
        printf "\033[%d;%dH" $row $((PART2_RES_LEFT_MARGIN_HALF + 1))
        # 用空格填充整行
        local col=0
        while [ $col -lt $((PART2_RES_WIDTH * 2)) ]; do
            printf " "
            col=$((col + 1))
        done
        row=$((row + 1))
    done
    
    # 光标归位到显示区域左上角
    printf "\033[%d;%dH" $((PART2_RES_TOP_MARGIN + 1)) $((PART2_RES_LEFT_MARGIN_HALF + 1))
}

# ========== 时间控制函数 ==========

# 获取经过的时间（秒，小数部分为毫秒）
part2_get_elapsed_time() {
    local current_time=$(date +%s.%N)
    # 使用awk进行浮点数计算（bc不可用）
    echo "$current_time $PART2_START_TIME" | awk '{printf "%.3f", $1 - $2}'
}

# 等待直到指定时间
part2_wait_until() {
    local target_time="$1"
    
    while true; do
        local elapsed=$(part2_get_elapsed_time)
        # 使用awk进行浮点数比较
        local comparison=$(awk -v e="$elapsed" -v t="$target_time" 'BEGIN {if (e >= t) print 1; else print 0}')
        if [ "$comparison" = "1" ]; then
            break
        fi
        
        # 休眠控制
        if command -v usleep >/dev/null 2>&1; then
            usleep 1000  # 1毫秒
        elif command -v sleep >/dev/null 2>&1 && sleep 0.001 2>/dev/null; then
            sleep 0.001
        else
            sleep 1
        fi
    done
}

# ========== 歌词样式应用函数 ==========

# 应用歌词样式
part2_apply_lyrics_style() {
    local content="$1"
    local has_special="$2"
    
    if [ "$has_special" -eq 1 ]; then
        # 将 **文本** 替换为青色加粗，其他部分为白色加粗
        local result=""
        local remaining="$content"
        
        while :
        do
            # 检查是否还包含 **文本**
            if ! echo "$remaining" | grep -q '\*\*.*\*\*'; then
                break
            fi
            
            # 提取 ** 之前的部分（白色）
            local before="${remaining%%\*\*}"
            if [ -n "$before" ]; then
                result="${result}${PART2_WHITE_BOLD}${before}${PART2_RESET}"
            fi
            
            # 移除 ** 之前的部分和第一个 **
            remaining="${remaining#*\*\*}"
            
            # 提取 ** 之间的部分（青色）
            local special="${remaining%%\*\*}"
            if [ -n "$special" ]; then
                result="${result}${PART2_CYAN_BOLD}${special}${PART2_RESET}"
            fi
            
            # 移除 ** 之间的部分和第二个 **
            remaining="${remaining#*\*\*}"
        done
        
        # 添加剩余部分（白色）
        if [ -n "$remaining" ]; then
            result="${result}${PART2_WHITE_BOLD}${remaining}${PART2_RESET}"
        fi
        
        echo "$result"
    else
        # 普通歌词：白色加粗
        echo "${PART2_WHITE_BOLD}${content}${PART2_RESET}"
    fi
}

# ========== 位置控制函数 ==========

# 根据位置描述计算显示坐标
part2_get_position() {
    local position_desc="$1"
    local row=0
    local col=0
    
    case "$position_desc" in
        *"右上"*)
            # 右上：显示区域顶行，右对齐
            row=$((PART2_RES_TOP_MARGIN + 1))
            col=$((PART2_RES_LEFT_MARGIN_HALF + PART2_RES_WIDTH * 2))
            ;;
        *"右下"*)
            # 右下：显示区域底行，右对齐
            row=$((PART2_RES_TOP_MARGIN + PART2_RES_HEIGHT))
            col=$((PART2_RES_LEFT_MARGIN_HALF + PART2_RES_WIDTH * 2))
            ;;
        *"左上"*)
            # 左上：显示区域顶行，左对齐
            row=$((PART2_RES_TOP_MARGIN + 1))
            col=$((PART2_RES_LEFT_MARGIN_HALF + 1))
            ;;
        *"左下"*)
            # 左下：显示区域底行，左对齐
            row=$((PART2_RES_TOP_MARGIN + PART2_RES_HEIGHT))
            col=$((PART2_RES_LEFT_MARGIN_HALF + 1))
            ;;
        *)
            # 默认：右上
            row=$((PART2_RES_TOP_MARGIN + 1))
            col=$((PART2_RES_LEFT_MARGIN_HALF + PART2_RES_WIDTH * 2))
            ;;
    esac
    
    echo "$row|$col"
}

# ========== 出现方式函数 ==========

# 根据出现方式显示文本
part2_display_with_animation() {
    local text="$1"
    local row="$2"
    local col="$3"
    local appear_type="$4"
    
    case "$appear_type" in
        *"瞬间"*)
            # 瞬间显示：直接输出
            printf "\033[%d;%dH%s" $row $col "$text"
            ;;
        *"从左到右顺序"*)
            # 从左到右顺序显示：逐字符动画，每个字0.15秒
            # 先将文本分割为字符数组，处理颜色代码
            
            # 使用printf将文本输出到临时变量，确保颜色代码正确
            local temp_text="${text}"
            
            # 逐字符处理
            local i=0
            local len=${#temp_text}
            local current_col=$col
            local in_escape=0
            local escape_seq=""
            
            while [ $i -lt $len ]; do
                local char="${temp_text:$i:1}"
                
                # 检查是否是转义序列开始
                if [ "$char" = $'\033' ]; then
                    in_escape=1
                    escape_seq="$char"
                elif [ "$in_escape" -eq 1 ]; then
                    # 正在收集转义序列
                    escape_seq="${escape_seq}${char}"
                    # 检查是否到达转义序列结束
                    if [ "$char" = "m" ]; then
                        # 输出整个转义序列（不占用显示位置）
                        printf "\033[%d;%dH%s" $row $current_col "$escape_seq"
                        in_escape=0
                        escape_seq=""
                    fi
                else
                    # 普通字符
                    printf "\033[%d;%dH%c" $row $current_col "$char"
                    current_col=$((current_col + 1))
                    # 延迟0.15秒
                    sleep 0.15
                fi
                
                i=$((i + 1))
            done
            ;;
        *)
            # 默认：瞬间显示
            printf "\033[%d;%dH%s" $row $col "$text"
            ;;
    esac
}

# ========== 视觉效果函数（硬编码版本）==========

# 场景1：top命令模拟
part2_scene1_top_simulation() {
    local start_time=$(part2_get_elapsed_time)
    local animation_duration=0.8  # 动画持续0.8秒
    local wait_duration=0.4  # 等待0.4秒后显示OVERLOADED
    local total_duration=1.2  # 总共1.2秒
    
    # 计算显示区域（从第二行开始，为歌词留出第一行）
    local display_row=$((PART2_RES_TOP_MARGIN + 3))
    local display_col=$((PART2_RES_LEFT_MARGIN_HALF + 2))
    local max_width=$((PART2_RES_WIDTH * 2 - 4))
    local max_height=$((PART2_RES_HEIGHT - 5))
    
    local process_count=8
    
    # 进程信息（硬编码，使用单个变量存储每个进程的信息）
    local pid_0=1000 pid_1=1001 pid_2=1002 pid_3=1003 pid_4=1004 pid_5=1005 pid_6=1006 pid_7=1007
    local user_0="root" user_1="root" user_2="root" user_3="root" user_4="root" user_5="root" user_6="root" user_7="root"
    local pr_0=20 pr_1=20 pr_2=20 pr_3=20 pr_4=20 pr_5=20 pr_6=20 pr_7=20
    local ni_0=0 ni_1=0 ni_2=0 ni_3=0 ni_4=0 ni_5=0 ni_6=0 ni_7=0
    local virt_0=100000 virt_1=110000 virt_2=120000 virt_3=130000 virt_4=140000 virt_5=150000 virt_6=160000 virt_7=170000
    local res_0=10000 res_1=11000 res_2=12000 res_3=13000 res_4=14000 res_5=15000 res_6=16000 res_7=17000
    local shr_0=5000 shr_1=5500 shr_2=6000 shr_3=6500 shr_4=7000 shr_5=7500 shr_6=8000 shr_7=8500
    local state_0="S" state_1="S" state_2="S" state_3="S" state_4="S" state_5="S" state_6="S" state_7="S"
    local mem_0=1.0 mem_1=1.1 mem_2=1.2 mem_3=1.3 mem_4=1.4 mem_5=1.5 mem_6=1.6 mem_7=1.7
    local time_0="0:00.00" time_1="0:00.01" time_2="0:00.02" time_3="0:00.03" time_4="0:00.04" time_5="0:00.05" time_6="0:00.06" time_7="0:00.07"
    local cmd_0="process_0" cmd_1="process_1" cmd_2="process_2" cmd_3="process_3" cmd_4="process_4" cmd_5="process_5" cmd_6="process_6" cmd_7="process_7"
    
    # 瞬间显示初始状态
    local r=0
    while [ $r -lt $max_height ]; do
        printf "\033[%d;%dH" $((display_row + r)) $display_col
        printf "%*s" $max_width ""
        r=$((r + 1))
    done
    
    # 显示top命令标题
    printf "\033[%d;%dH" $display_row $display_col
    printf "${PART2_WHITE_BOLD}top - $(date '+%H:%M:%S') up 0s,  1 user,  load average: 0.00, 0.01, 0.05${PART2_RESET}"
    
    printf "\033[%d;%dH" $((display_row + 1)) $display_col
    printf "${PART2_WHITE_BOLD}Tasks:   ${process_count} total,   1 running,   7 sleeping,   0 stopped,   0 zombie${PART2_RESET}"
    
    printf "\033[%d;%dH" $((display_row + 2)) $display_col
    printf "${PART2_WHITE_BOLD}%Cpu(s):  0.0 us,  0.0 sy,  0.0 ni, 100.0 id,  0.0 wa,  0.0 hi,  0.0 si${PART2_RESET}"
    
    # 显示进程列表
    printf "\033[%d;%dH" $((display_row + 3)) $display_col
    printf "${PART2_WHITE_BOLD}  PID USER      PR  NI    VIRT    RES    SHR S  %%CPU %%MEM     TIME+ COMMAND${PART2_RESET}"
    
    local i=0
    while [ $i -lt $process_count ]; do
        # 使用eval获取进程信息
        eval "local pid=\$pid_${i}"
        eval "local user=\$user_${i}"
        eval "local pr=\$pr_${i}"
        eval "local ni=\$ni_${i}"
        eval "local virt=\$virt_${i}"
        eval "local res=\$res_${i}"
        eval "local shr=\$shr_${i}"
        eval "local state=\$state_${i}"
        eval "local mem=\$mem_${i}"
        eval "local time=\$time_${i}"
        eval "local cmd=\$cmd_${i}"
        
        # 初始CPU占用率：10-30%
        local cpu_percent=$((RANDOM % 21 + 10))
        local cpu_color="${PART2_YELLOW}"
        
        printf "\033[%d;%dH" $((display_row + 4 + i)) $display_col
        printf "%5d %-9s %3s %3s %7d %6d %6d %1s ${cpu_color}%5.1f${PART2_RESET} %5.1f %9s %-15s" \
            "$pid" "$user" "$pr" "$ni" "$virt" "$res" "$shr" "$state" "$cpu_percent" "$mem" "$time" "$cmd"
        
        i=$((i + 1))
    done
    
    # 快速刷新CPU占用率，飙升到999.9%（4帧，每帧0.2秒，总共0.8秒）
    local frame=0
    while [ $frame -lt 4 ]; do
        local elapsed=$(part2_get_elapsed_time)
        elapsed=$(awk -v e="$elapsed" -v s="$start_time" 'BEGIN {printf "%.3f", e - s}')
        
        # 计算当前进度（0-1）
        local progress=$(awk -v e="$elapsed" -v d="$animation_duration" 'BEGIN {p = e / d; if (p > 1) p = 1; printf "%.2f", p}')
        
        i=0
        while [ $i -lt $process_count ]; do
            # 使用eval获取进程信息
            eval "local pid=\$pid_${i}"
            eval "local user=\$user_${i}"
            eval "local pr=\$pr_${i}"
            eval "local ni=\$ni_${i}"
            eval "local virt=\$virt_${i}"
            eval "local res=\$res_${i}"
            eval "local shr=\$shr_${i}"
            eval "local state=\$state_${i}"
            eval "local mem=\$mem_${i}"
            eval "local time=\$time_${i}"
            eval "local cmd=\$cmd_${i}"
            
            # CPU占用率：初始值 + (999.9 - 初始值) * 进度
            local base_cpu=$((RANDOM % 21 + 10))
            local target_cpu=999.9
            local current_cpu=$(awk -v b="$base_cpu" -v t="$target_cpu" -v p="$progress" 'BEGIN {printf "%.1f", b + (t - b) * p}')
            
            # 颜色：>50%为红色
            local cpu_color="${PART2_YELLOW}"
            if [ $(awk -v c="$current_cpu" 'BEGIN {if (c > 50.0) print 1; else print 0}') -eq 1 ]; then
                cpu_color="${PART2_RED}"
            fi
            
            # 替换整行
            printf "\033[%d;%dH" $((display_row + 4 + i)) $display_col
            printf "%5d %-9s %3s %3s %7d %6d %6d %1s ${cpu_color}%5.1f${PART2_RESET} %5.1f %9s %-15s" \
                "$pid" "$user" "$pr" "$ni" "$virt" "$res" "$shr" "$state" "$current_cpu" "$mem" "$time" "$cmd"
            
            i=$((i + 1))
        done
        
        frame=$((frame + 1))
        
        # 延迟0.2秒
        sleep 0.2
    done
    
    # 等待0.4秒
    sleep 0.4
    
    # 清空显示区域
    r=0
    while [ $r -lt $max_height ]; do
        printf "\033[%d;%dH" $((display_row + r)) $display_col
        printf "%*s" $max_width ""
        r=$((r + 1))
    done
    
    # 显示OVERLOADED
    local overloaded_text="[OVERLOADED]"
    local text_len=${#overloaded_text}
    local center_col=$((display_col + max_width / 2 - text_len / 2))
    local center_row=$((display_row + max_height / 2))
    
    printf "\033[%d;%dH" $center_row $center_col
    printf "${PART2_RED_BG_BLACK_TEXT}%s${PART2_RESET}" "$overloaded_text"
}

# 场景2：shell代码显示和字符替换
part2_scene2_shell_code() {
    local start_time=$(part2_get_elapsed_time)
    local duration=1.89  # 持续约1.89秒
    
    # 计算显示区域（从第二行开始，为歌词留出第一行）
    local display_row=$((PART2_RES_TOP_MARGIN + 3))
    local display_col=$((PART2_RES_LEFT_MARGIN_HALF + 2))
    local max_width=$((PART2_RES_WIDTH * 2 - 4))
    local max_height=$((PART2_RES_HEIGHT - 5))
    
    # 代码行（硬编码）
    local code_0="#!/bin/bash"
    local code_1="echo \"I HOPE...\""
    local code_2="for day in {1..365}; do"
    local code_3="    echo \" ...FOR A BETTER WORLD\""
    local code_4="    if [ \$day -eq 100 ]; then"
    local code_5="        echo \"Keep going...\""
    local code_6="    fi"
    local code_7="done"
    local code_8="echo \"Never give up\""
    
    local code_count=9
    local current_line=0
    local elapsed=0
    
    # 快速显示代码行
    while [ $current_line -lt $code_count ]; do
        elapsed=$(part2_get_elapsed_time)
        elapsed=$(awk -v e="$elapsed" -v s="$start_time" 'BEGIN {printf "%.3f", e - s}')
        
        # 获取当前行
        local line_content=$(eval echo "\$code_${current_line}")
        printf "\033[%d;%dH" $((display_row + current_line)) $display_col
        printf "${PART2_WHITE_BOLD}%s${PART2_RESET}" "$line_content"
        
        current_line=$((current_line + 1))
        
        # 短暂延迟
        if command -v usleep >/dev/null 2>&1; then
            usleep 100000  # 100毫秒
        else
            sleep 0.1
        fi
    done
    
    # 等待到接近结束时间
    local remaining_time=$(awk -v e="$elapsed" -v d="$duration" 'BEGIN {if (d - e > 0) printf "%.3f", d - e; else print "0"}')
    if [ $(awk -v r="$remaining_time" 'BEGIN {if (r > 0.3) print 1; else print 0}') -eq 1 ]; then
        sleep $(awk -v r="$remaining_time" 'BEGIN {printf "%.2f", r - 0.3}')
    fi
    
    # 随机替换20-30个字符为空格
    local replace_count=$((RANDOM % 11 + 20))  # 20-30
    local i=0
    while [ $i -lt $replace_count ]; do
        # 随机选择一行
        local line_idx=$((RANDOM % code_count))
        local line_content=$(eval echo "\$code_${line_idx}")
        local line_len=${#line_content}
        
        if [ $line_len -gt 0 ]; then
            # 随机选择一个字符位置
            local char_idx=$((RANDOM % line_len))
            
            # 替换为空格（使用更安全的方法）
            local new_line=""
            local j=0
            while [ $j -lt $line_len ]; do
                if [ $j -eq $char_idx ]; then
                    new_line="${new_line} "
                else
                    new_line="${new_line}${line_content:$j:1}"
                fi
                j=$((j + 1))
            done
            
            # 更新变量
            eval "code_${line_idx}=\"\$new_line\""
            
            # 重新显示该行
            printf "\033[%d;%dH" $((display_row + line_idx)) $display_col
            printf "${PART2_WHITE_BOLD}%s${PART2_RESET}" "$new_line"
        fi
        
        i=$((i + 1))
        
        # 极短延迟
        if command -v usleep >/dev/null 2>&1; then
            usleep 10000  # 10毫秒
        else
            sleep 0.01
        fi
    done
}

# 场景3：Permission Denied大量输出
part2_scene3_permission_denied() {
    local start_time=$(part2_get_elapsed_time)
    local duration=2.13  # 持续约2.13秒
    
    # 计算显示区域（从第二行开始，为歌词留出第一行）
    local display_row=$((PART2_RES_TOP_MARGIN + 2))
    local display_col=$((PART2_RES_LEFT_MARGIN_HALF + 1))
    local max_width=$((PART2_RES_WIDTH * 2))
    local max_height=$((PART2_RES_HEIGHT - 1))
    
    # Permission Denied文本
    local denied_text="Permission Denied"
    local denied_len=${#denied_text}
    
    local elapsed=0
    local row=0
    
    # 快速填充整个显示区域
    while [ $row -lt $max_height ]; do
        elapsed=$(part2_get_elapsed_time)
        elapsed=$(awk -v e="$elapsed" -v s="$start_time" 'BEGIN {printf "%.3f", e - s}')
        
        # 检查是否已经超时
        if [ $(awk -v e="$elapsed" -v d="$duration" 'BEGIN {if (e >= d) print 1; else print 0}') -eq 1 ]; then
            break
        fi
        
        # 在每行随机位置显示Permission Denied
        local col=$((RANDOM % (max_width - denied_len)))
        printf "\033[%d;%dH" $((display_row + row)) $((display_col + col))
        printf "${PART2_RED}%s${PART2_RESET}" "$denied_text"
        
        row=$((row + 1))
        
        # 短暂延迟
        if command -v usleep >/dev/null 2>&1; then
            usleep 50000  # 50毫秒
        else
            sleep 0.05
        fi
    done
    
    # 继续填充剩余空间
    while [ $row -lt $max_height ]; do
        elapsed=$(part2_get_elapsed_time)
        elapsed=$(awk -v e="$elapsed" -v s="$start_time" 'BEGIN {printf "%.3f", e - s}')
        
        if [ $(awk -v e="$elapsed" -v d="$duration" 'BEGIN {if (e >= d) print 1; else print 0}') -eq 1 ]; then
            break
        fi
        
        local col=$((RANDOM % (max_width - denied_len)))
        printf "\033[%d;%dH" $((display_row + row)) $((display_col + col))
        printf "${PART2_RED}%s${PART2_RESET}" "$denied_text"
        
        row=$((row + 1))
        
        if command -v usleep >/dev/null 2>&1; then
            usleep 30000  # 30毫秒
        else
            sleep 0.03
        fi
    done
}

# 场景4：HOPE显示和错误覆盖
part2_scene4_hope_and_errors() {
    local start_time=$(part2_get_elapsed_time)
    local duration=5.0  # 持续5秒后退出
    
    # 计算显示区域（从第二行开始，为歌词留出第一行）
    local display_row=$((PART2_RES_TOP_MARGIN + 2))
    local display_col=$((PART2_RES_LEFT_MARGIN_HALF + 1))
    local max_width=$((PART2_RES_WIDTH * 2))
    local max_height=$((PART2_RES_HEIGHT - 1))
    
    # HOPE文本
    local hope_text="◆ H  O  P  E ◆"
    local hope_len=${#hope_text}
    local center_row=$((display_row + max_height / 2))
    local center_col=$((display_col + max_width / 2 - hope_len / 2))
    
    # 显示绿色的HOPE
    printf "\033[%d;%dH" $center_row $center_col
    printf "${PART2_GREEN}%s${PART2_RESET}" "$hope_text"
    
    # 短暂延迟
    sleep 0.5
    
    # 错误消息列表
    local error_messages="kernel error: page fault at address 0x00000000
systemd failure: service crashed unexpectedly
cron alert: job execution failed
kernel panic: unable to mount root filesystem
segmentation fault: core dumped
I/O error: device not responding
memory allocation failed: out of memory
network timeout: connection refused
authentication failed: invalid credentials
permission denied: access is denied"
    
    local error_count=$(echo "$error_messages" | wc -l)
    local elapsed=0
    
    # 快速覆盖HOPE
    local i=0
    while [ $i -lt 50 ]; do  # 显示50条错误消息
        elapsed=$(part2_get_elapsed_time)
        elapsed=$(awk -v e="$elapsed" -v s="$start_time" 'BEGIN {printf "%.3f", e - s}')
        
        # 随机选择位置
        local row=$((display_row + RANDOM % max_height))
        local col=$((display_col + RANDOM % (max_width - 30)))
        
        # 随机选择错误消息
        local error_idx=$((RANDOM % error_count))
        local error_msg=$(echo "$error_messages" | sed -n "$((error_idx + 1))p")
        
        # 截断消息以适应宽度
        local max_msg_len=$((max_width - col + display_col))
        if [ ${#error_msg} -gt $max_msg_len ]; then
            error_msg="${error_msg:0:$max_msg_len}"
        fi
        
        # 显示红色错误消息
        printf "\033[%d;%dH" $row $col
        printf "${PART2_RED}%s${PART2_RESET}" "$error_msg"
        
        i=$((i + 1))
        
        # 极短延迟
        if command -v usleep >/dev/null 2>&1; then
            usleep 20000  # 20毫秒
        else
            sleep 0.02
        fi
    done
    
    # 清屏
    part2_clear_display_area
    
    # 显示黄色的CONNECTION LOST
    local lost_text="CONNECTION LOST"
    local lost_len=${#lost_text}
    local lost_center_row=$((display_row + max_height / 2))
    local lost_center_col=$((display_col + max_width / 2 - lost_len / 2))
    
    printf "\033[%d;%dH" $lost_center_row $lost_center_col
    printf "${PART2_YELLOW}%s${PART2_RESET}" "$lost_text"
    
    # 等待一段时间后退出
    sleep 2.0
}

# ========== 主控制函数（硬编码版本）==========

# Part.2 主函数
part2_main() {
    # 初始化
    part2_init "$1" "$2" "$3" "$4"
    
    # ========== 场景1：0.000秒 ==========
    # 等待到0.000秒（立即开始）
    part2_wait_until "0.000"
    
    # 显示歌词：<**反乌托邦**中的争夺>（右上，瞬间显示）
    local lyrics1="反乌托邦中的争夺"
    local styled_lyrics1=$(part2_apply_lyrics_style "$lyrics1" 1)
    local pos1=$(part2_get_position "位置：右上")
    local row1=$(echo "$pos1" | cut -d'|' -f1)
    local col1=$(echo "$pos1" | cut -d'|' -f2)
    part2_display_with_animation "$styled_lyrics1" $row1 $col1 "出现：瞬间"
    
    # 立即执行场景1视觉效果（从第二行开始，与歌词同时进行）
    part2_scene1_top_simulation
    
    # 清屏
    part2_clear_display_area
    
    # 等待到2.000秒（场景1耗时1.2秒，需要等待0.8秒到2.000秒）
    part2_wait_until "2.000"
    
    # ========== 场景2：2.000秒 ==========
    # 显示歌词：<把愿望敲碎成**粉末**>（右上，从左到右顺序）
    local lyrics2="把愿望敲碎成粉末"
    local styled_lyrics2=$(part2_apply_lyrics_style "$lyrics2" 1)
    local pos2=$(part2_get_position "位置：右上")
    local row2=$(echo "$pos2" | cut -d'|' -f1)
    local col2=$(echo "$pos2" | cut -d'|' -f2)
    part2_display_with_animation "$styled_lyrics2" $row2 $col2 "出现：从左到右顺序"
    
    # 立即执行场景2视觉效果（从第二行开始，与歌词同时进行）
    part2_scene2_shell_code
    
    # 清屏
    part2_clear_display_area
    
    # 等待到4.000秒
    part2_wait_until "4.000"
    
    # ========== 场景3：4.000秒 ==========
    # 显示歌词：<**心灵**也被挂上门锁>（右上，从左到右顺序）
    local lyrics3="心灵也被挂上门锁"
    local styled_lyrics3=$(part2_apply_lyrics_style "$lyrics3" 1)
    local pos3=$(part2_get_position "位置：右上")
    local row3=$(echo "$pos3" | cut -d'|' -f1)
    local col3=$(echo "$pos3" | cut -d'|' -f2)
    part2_display_with_animation "$styled_lyrics3" $row3 $col3 "出现：从左到右顺序"
    
    # 立即执行场景3视觉效果（从第二行开始，与歌词同时进行）
    part2_scene3_permission_denied
    
    # 清屏
    part2_clear_display_area
    
    # 等待到6.000秒
    part2_wait_until "6.000"
    
    # ========== 场景4：6.000秒 ==========
    # 显示歌词：<看不清**灯火**>（右下，从左到右顺序）
    local lyrics4="看不清灯火"
    local styled_lyrics4=$(part2_apply_lyrics_style "$lyrics4" 1)
    local pos4=$(part2_get_position "位置：右下")
    local row4=$(echo "$pos4" | cut -d'|' -f1)
    local col4=$(echo "$pos4" | cut -d'|' -f2)
    part2_display_with_animation "$styled_lyrics4" $row4 $col4 "出现：从左到右顺序"
    
    # 立即执行场景4视觉效果（从第二行开始，与歌词同时进行）
    part2_scene4_hope_and_errors
    
    # 清理和恢复
    part2_cleanup
    
    # 退出程序
    exit 0
}

# 清理函数
part2_cleanup() {
    # 显示光标
    printf "\033[?25h"
    
    # 重置颜色
    printf "\033[0m"
    
    # 光标归位
    printf "\033[H"
    
    # 清屏
    clear
}