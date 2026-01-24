#!/bin/sh

# part1_functions.sh - Part.1 前奏动画函数库
# 功能：实现歌曲前奏的终端动画效果，包括时间精确控制、文本显示、动画效果

# ========== 全局变量 ==========
PART1_START_TIME=""
PART1_RES_WIDTH=0
PART1_RES_HEIGHT=0
PART1_RES_TOP_MARGIN=0
PART1_RES_LEFT_MARGIN_HALF=0

# 颜色定义
PART1_RESET=""
PART1_TIMESTAMP_COLOR=""
PART1_ENGLISH_COLOR=""
PART1_CHINESE_COLOR=""
PART1_SPECIAL_COLOR=""
PART1_PROMPT_COLOR=""
PART1_CREATOR_COLOR=""
PART1_RED_BLOCK=""

# 剧本数据（去除括号备注）
# 格式：时间戳|是否应用红色方块动画(1=是,0=否)|内容
PART1_SCRIPT_DATA=(
    "0.000|1|Establishing connection to unverified host..."
    "0.000|1|Host fingerprint not found in local database"
    "0.000|1|Proceeding with automatic verification protocol"
    "2.000|1|Generating new host identity signature..."
    "2.000|1|Comparing with secure baseline patterns..."
    "2.000|1|Risk assessment: Acceptable for temporary session"
    "4.000|1|Adding host to temporary trust cache"
    "4.000|1|Connection authorized under restricted mode"
    "4.000|1|Security level: Provisional (monitored)"
    "6.000|1|Secure channel established with safeguards"
    "6.000|1|Session logged for security review"
    "6.000|1|Temporary access granted to [UTOPIA]"
    "8.000|0|root@UNK#OW#$ _"
)

# ========== 初始化函数 ==========

# 初始化Part1显示环境
part1_init() {
    # 接收Part0传递的分辨率参数
    PART1_RES_WIDTH="$1"
    PART1_RES_HEIGHT="$2"
    PART1_RES_TOP_MARGIN="$3"
    PART1_RES_LEFT_MARGIN_HALF="$4"
    
    # 初始化 Part1 颜色系统
    # 在Android Termux环境中，ANSI颜色可能不被支持
    # 使用无颜色版本确保兼容性
    
    PART1_RESET="\033[0m"
    PART1_TIMESTAMP=""      # 无颜色 - 时间戳
    PART1_ENGLISH=""        # 无颜色 - 英文内容
    PART1_CHINESE=""        # 无颜色 - 中文内容
    PART1_SPECIAL=""        # 无颜色 - 特殊标记
    PART1_CREATOR=""        # 无颜色 - 创作者信息
    PART1_RED_BLOCK="█"     # 红色方块字符（不带颜色代码，颜色在替换时应用）
    
    # 设置ANSI滚动区域（4:3显示区域）
    local scroll_top=$((PART1_RES_TOP_MARGIN + 1))
    local scroll_bottom=$((PART1_RES_TOP_MARGIN + PART1_RES_HEIGHT))
    printf "\033[%d;%dr" $scroll_top $scroll_bottom
    
    # 清空显示区域
    part1_clear_display_area
    
    # 记录开始时间
    PART1_START_TIME=$(date +%s.%N)
    
    # 隐藏光标
    printf "\033[?25l"
}

# 清空显示区域
part1_clear_display_area() {
    local row=$((PART1_RES_TOP_MARGIN + 1))
    local end_row=$((PART1_RES_TOP_MARGIN + PART1_RES_HEIGHT))
    
    while [ $row -le $end_row ]; do
        printf "\033[%d;%dH" $row $((PART1_RES_LEFT_MARGIN_HALF + 1))
        # 用空格填充整行
        local col=0
        while [ $col -lt $((PART1_RES_WIDTH * 2)) ]; do
            printf " "
            col=$((col + 1))
        done
        row=$((row + 1))
    done
}

# ========== 时间控制函数 ==========

# 获取经过的时间（秒，小数部分为毫秒）
part1_get_elapsed_time() {
    local current_time=$(date +%s.%N)
    # 使用awk进行浮点数计算（bc不可用）
    echo "$current_time $PART1_START_TIME" | awk '{printf "%.3f", $1 - $2}'
}

# 等待直到指定时间
part1_wait_until() {
    local target_time="$1"
    
    while true; do
        local elapsed=$(part1_get_elapsed_time)
        # 使用awk进行浮点数比较
        local comparison=$(awk -v e="$elapsed" -v t="$target_time" 'BEGIN {if (e >= t) print 1; else print 0}')
        if [ "$comparison" = "1" ]; then
            break
        fi
        
        # 休眠控制
        if command -v usleep >/dev/null 2>&1; then
            usleep 1000  # 1毫秒
        elif command -v sleep >/dev/null 2>&1 && sleep 0.001 2>/dev/null; then
            # 支持小数秒的sleep
            sleep 0.001
        else
            # 最小精度为1秒
            sleep 1
        fi
    done
}

# ========== 文本处理函数 ==========

# 应用红色方块动画效果
# 参数：文本内容，当前时间（0-12秒），是否应用动画
part1_apply_red_block_effect() {
    local text="$1"
    local current_time="$2"
    local apply_animation="$3"
    
    # 如果不需要应用动画，直接返回原文本
    if [ "$apply_animation" -eq 0 ]; then
        echo "$text"
        return
    fi
    
    # 0-8秒不进行替换，8-12秒从0%增加到100%
    # 计算替换比例（8-12秒线性增加到100%）
    local replace_percent
    if [ $(awk -v t="$current_time" 'BEGIN {if (t < 8) print 1; else print 0}') -eq 1 ]; then
        # 0-8秒：不替换
        replace_percent=0
    else
        # 8-12秒：从0%线性增加到100%
        replace_percent=$(awk -v t="$current_time" 'BEGIN {percent = (t-8)/4.0*100; if (percent < 0) percent = 0; if (percent > 100) percent = 100; printf "%d", percent}')
    fi
    
    # 确保百分比在0-100范围内
    if [ "$replace_percent" -lt 0 ]; then
        replace_percent=0
    elif [ "$replace_percent" -gt 100 ]; then
        replace_percent=100
    fi
    
    # 如果替换百分比为0，直接返回原文本
    if [ "$replace_percent" -eq 0 ]; then
        echo "$text"
        return
    fi
    
    # 生成随机数（0-99）
    local random_seed=$(date +%s%N | cut -b10-13)
    RANDOM=$((random_seed % 32767))
    local rand_num=$((RANDOM % 100))
    
    # 如果随机数小于替换百分比，则将整行替换为红色方块
    if [ "$rand_num" -lt "$replace_percent" ]; then
        # 生成与原文本长度相同的红色方块字符串
        local text_length=${#text}
        local result=""
        local i=0
        while [ $i -lt $text_length ]; do
            result="${result}${PART1_RED_BLOCK}"
            i=$((i + 1))
        done
        echo "\033[31m${result}\033[0m"
    else
        # 保留原文本
        echo "$text"
    fi
}

# 判断文本类型并应用相应颜色
part1_apply_color() {
    local text="$1"
    
    # 检测文本类型
    if [[ "$text" =~ ^\[[0-9]+\.[0-9]+\]$ ]]; then
        # 时间戳格式 [00.000]
        echo "${PART1_TIMESTAMP_COLOR}${text}${PART1_RESET}"
    elif [[ "$text" == "root@UNK#OW#$ _" ]]; then
        # 命令行提示符
        echo "${PART1_PROMPT_COLOR}${text}${PART1_RESET}"
    elif [[ "$text" == "作/编/混/调/ MV：乌托邦 P" ]]; then
        # 创作者信息
        echo "${PART1_CREATOR_COLOR}${text}${PART1_RESET}"
    elif [[ "$text" =~ [\u4e00-\u9fff] ]]; then
        # 包含中文字符
        echo "${PART1_CHINESE_COLOR}${text}${PART1_RESET}"
    elif [[ "$text" =~ \[UTOPIA\] ]]; then
        # 特殊标记
        echo "${PART1_SPECIAL_COLOR}${text}${PART1_RESET}"
    else
        # 英文内容
        echo "${PART1_ENGLISH_COLOR}${text}${PART1_RESET}"
    fi
}

# ========== 显示函数 ==========

# 在显示区域内显示文本（支持滚动）
part1_display_text() {
    local text="$1"
    local current_time="$2"
    
    # 应用红色方块效果
    local animated_text=$(part1_apply_red_block_effect "$text" "$current_time")
    
    # 应用颜色
    local colored_text=$(part1_apply_color "$animated_text")
    
    # 移动到显示区域底部
    local display_bottom=$((PART1_RES_TOP_MARGIN + PART1_RES_HEIGHT))
    printf "\033[%d;%dH" $display_bottom $((PART1_RES_LEFT_MARGIN_HALF + 1))
    
    # 显示文本
    echo -ne "$colored_text"
    
    # 触发滚动（新行）
    printf "\n"
}

# 显示时间戳
part1_display_timestamp() {
    local timestamp="$1"
    local current_time="$2"
    
    # 格式化时间戳为 [00.000]
    # 移除前导零（如果有）
    local formatted_timestamp="[$timestamp]"
    formatted_timestamp=$(echo "$formatted_timestamp" | sed 's/^\[0/[/')
    
    # 应用红色方块效果
    local animated_timestamp=$(part1_apply_red_block_effect "$formatted_timestamp" "$current_time")
    
    # 应用时间戳颜色
    local colored_timestamp="${PART1_TIMESTAMP_COLOR}${animated_timestamp}${PART1_RESET}"
    
    # 移动到显示区域底部
    local display_bottom=$((PART1_RES_TOP_MARGIN + PART1_RES_HEIGHT))
    printf "\033[%d;%dH" $display_bottom $((PART1_RES_LEFT_MARGIN_HALF + 1))
    
    # 显示时间戳
    echo -ne "$colored_timestamp"
    
    # 触发滚动（新行）
    printf "\n"
}

# ========== 主控制函数 ==========

# Part.1 主函数
part1_main() {
    # 初始化
    part1_init "$1" "$2" "$3" "$4"
    
    # 初始化显示位置（从上方开始）
    local current_row=$PART1_RES_TOP_MARGIN
    local display_area_height=$PART1_RES_HEIGHT
    local total_lines=0
    local scroll_enabled=0
    
    # 清空显示区域
    for i in $(seq 1 $display_area_height); do
        printf "\033[%d;%dH" $((PART1_RES_TOP_MARGIN + i - 1)) $((PART1_RES_LEFT_MARGIN_HALF + 1))
        printf "%*s" $((PART1_RES_WIDTH * 2)) ""
    done
    
    # 遍历剧本数据
    for script_item in "${PART1_SCRIPT_DATA[@]}"; do
        # 解析时间戳、动画标记和内容
        local timestamp=$(echo "$script_item" | cut -d'|' -f1)
        local apply_animation=$(echo "$script_item" | cut -d'|' -f2)
        local content=$(echo "$script_item" | cut -d'|' -f3-)
        
        # 等待到指定时间
        part1_wait_until "$timestamp"
        
        # 获取当前时间（用于动画效果）
        local current_time=$(part1_get_elapsed_time)
        
        # 计算当前内容的行数（现在每条剧本只有一行）
        local content_lines=1
        
        # 检查是否需要启用滚动
        if [ $((total_lines + content_lines)) -gt $display_area_height ]; then
            scroll_enabled=1
        fi
        
        if [ "$scroll_enabled" -eq 1 ]; then
            # 滚动模式：计算需要向上移动的行数
            local lines_to_move=$content_lines
            # 如果当前行位置加上新行数会超过显示区域，则需要滚动
            if [ $((current_row + lines_to_move - PART1_RES_TOP_MARGIN)) -gt $display_area_height ]; then
                local overflow=$((current_row + lines_to_move - PART1_RES_TOP_MARGIN - display_area_height))
                # 移动光标到显示区域底部并向上滚动overflow行
                printf "\033[%d;%dH" $((PART1_RES_TOP_MARGIN + display_area_height)) $((PART1_RES_LEFT_MARGIN_HALF + 1))
                for i in $(seq 1 $overflow); do
                    printf "\n"
                done
                # 重新定位到正确的位置
                current_row=$((PART1_RES_TOP_MARGIN + display_area_height - lines_to_move))
            fi
        fi
        
        # 按行显示内容（不显示时间戳）
        # 现在每条剧本只有一行，直接显示
        if [ -n "$content" ]; then
            printf "\033[%d;%dH" $current_row $((PART1_RES_LEFT_MARGIN_HALF + 1))
            local animated_text=$(part1_apply_red_block_effect "$content" "$current_time" "$apply_animation")
            printf "${PART1_ENGLISH}${animated_text}${PART1_RESET}"
            
            # 保存行信息用于后续动画更新
            eval "PART1_LINE_${total_lines}_CONTENT=\"\$content\""
            eval "PART1_LINE_${total_lines}_ANIMATION=\$apply_animation"
            eval "PART1_LINE_${total_lines}_ROW=\$current_row"
            
            current_row=$((current_row + 1))
        fi
        
        # 不添加空行分隔，因为已经手动分行了
        
        # 更新总行数
        total_lines=$((total_lines + content_lines))
    done
    
    # 继续动画直到12秒，持续更新所有已显示的行
    local end_time=12.000
    local animation_start_time=8.000
    while true; do
        local current_time=$(part1_get_elapsed_time)
        
        # 使用awk进行浮点数比较
        local comparison=$(awk -v c="$current_time" -v e="$end_time" 'BEGIN {if (c >= e) print 1; else print 0}')
        if [ "$comparison" = "1" ]; then
            break
        fi
        
        # 只有在8秒后才更新动画
        local should_update=$(awk -v t="$current_time" 'BEGIN {if (t >= 8) print 1; else print 0}')
        if [ "$should_update" -eq 1 ]; then
            # 遍历所有已显示的行，更新动画效果
            local line_idx=0
            while [ $line_idx -lt $total_lines ]; do
                # 获取行信息
                eval "local line_content=\"\$PART1_LINE_${line_idx}_CONTENT\""
                eval "local line_animation=\$PART1_LINE_${line_idx}_ANIMATION"
                eval "local line_row=\$PART1_LINE_${line_idx}_ROW"
                
                # 重新计算并显示动画效果
                if [ -n "$line_content" ] && [ "$line_animation" -eq 1 ]; then
                    printf "\033[%d;%dH" $line_row $((PART1_RES_LEFT_MARGIN_HALF + 1))
                    local animated_text=$(part1_apply_red_block_effect "$line_content" "$current_time" "$line_animation")
                    printf "${PART1_ENGLISH}${animated_text}${PART1_RESET}"
                fi
                
                line_idx=$((line_idx + 1))
            done
        fi
        
        # 短暂休眠
        if command -v usleep >/dev/null 2>&1; then
            usleep 50000  # 50毫秒
        else
            sleep 0.05
        fi
    done
    
    # 12秒后，等待0.1秒
    sleep 0.1
    
    # 清除前12行连接日志（从PART1_RES_TOP_MARGIN开始，清除12行）
    for i in $(seq 0 11); do
        local row=$((PART1_RES_TOP_MARGIN + i))
        printf "\033[%d;%dH" $row $((PART1_RES_LEFT_MARGIN_HALF + 1))
        printf "%*s" $((PART1_RES_WIDTH * 2)) ""
    done
    
    # 将root@UNK#OW#$ _这一行变为红色（第13行）
    local prompt_row=$((PART1_RES_TOP_MARGIN + 12))
    printf "\033[%d;%dH" $prompt_row $((PART1_RES_LEFT_MARGIN_HALF + 1))
    printf "\033[31mroot@UNK#OW#$ _\033[0m"
    
    # 清理和恢复
    part1_cleanup
}

# 清理函数
part1_cleanup() {
    # 重置滚动区域
    printf "\033[r"
    
    # 显示光标
    printf "\033[?25h"
    
    # 重置颜色
    printf "\033[0m"
    
    # 光标归位
    printf "\033[H"
}