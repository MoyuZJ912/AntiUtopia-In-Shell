#!/bin/sh

# 解析参数
SHOW_TO_USER=0
for arg in "$@"; do
    case "$arg" in
        -showtouser=1)
            SHOW_TO_USER=1
            ;;
        -showtouser=0)
            SHOW_TO_USER=0
            ;;
        *)
            # 忽略未知参数
            ;;
    esac
done

# 检查是否在终端中运行
if [ -t 0 ] && [ -t 1 ]; then
    if ! stty size 2>/dev/null; then
        echo "ERROR: 无法获取终端尺寸" >&2
        exit 1
    fi
else
    echo "ERROR: 未在终端中运行" >&2
    exit 1
fi

# 获取终端尺寸
set -- $(stty size)
HEIGHT=$1
WIDTH_HALF=$2

# 计算4:3显示区域的函数
calculate_43_area() {
    local width_half=$1
    local height=$2
    
    # 转换为全角宽度
    local width_full=$((width_half / 2))
    
    # 验证最小分辨率
    local min_width_full=20   # 20个全角字符 = 40个半角字符
    local min_height=30       # 30行高度
    
    if [ $width_full -lt $min_width_full ] || [ $height -lt $min_height ]; then
        echo "ERROR"
        return 1
    fi
    
    # 计算4:3比例的区域（使用全角宽度）
    local area_width_full area_height
    
    if [ $width_full -lt $height ]; then
        # 宽度较小，以宽度为基准
        area_width_full=$width_full
        area_height=$((area_width_full * 3 / 4))
    else
        # 高度较小，以高度为基准
        area_height=$height
        area_width_full=$((area_height * 4 / 3))
    fi
    
    # 确保不超过终端尺寸并保持4:3比例
    while [ $area_width_full -gt $width_full ] || [ $area_height -gt $height ]; do
        area_width_full=$((area_width_full - 2))
        area_height=$((area_width_full * 3 / 4))
    done
    
    # 确保最小尺寸
    if [ $area_width_full -lt 4 ]; then
        area_width_full=4
        area_height=3
    fi
    
    # 返回结果
    echo "$area_width_full $area_height"
    return 0
}

# 计算4:3区域
AREA_INFO=$(calculate_43_area $WIDTH_HALF $HEIGHT)

if [ "$AREA_INFO" = "ERROR" ]; then
    if [ "$SHOW_TO_USER" = "1" ]; then
        clear
        printf "\033[%d;%dH" $((HEIGHT/2)) $(((WIDTH_HALF-40)/2))
        printf "\033[1;31m终端尺寸太小，最小需要40x30字符\033[0m"
        printf "\033[%d;%dH" $((HEIGHT/2+1)) $(((WIDTH_HALF-30)/2))
        printf "当前尺寸: ${WIDTH_HALF}x${HEIGHT}"
        sleep 2
    fi
    echo "ERROR" >&2
    exit 1
fi

# 解析返回的区域尺寸（全角单位）
AREA_WIDTH_FULL=$(echo "$AREA_INFO" | awk '{print $1}')
AREA_HEIGHT=$(echo "$AREA_INFO" | awk '{print $2}')

# 转换为半角宽度用于显示
AREA_WIDTH_HALF=$((AREA_WIDTH_FULL * 2))

# 计算居中位置
TOP_MARGIN=$(((HEIGHT - AREA_HEIGHT) / 2))
LEFT_MARGIN_HALF=$(((WIDTH_HALF - AREA_WIDTH_HALF) / 2))

# 如果需要展示给用户
if [ "$SHOW_TO_USER" = "1" ]; then
    # 隐藏光标
    printf "\033[?25l"
    
    # 捕获Ctrl-C信号，在退出前恢复光标
    trap 'printf "\033[?25h\033[0m\033[H"; exit' INT TERM
    
    # 清屏
    clear
    
    # 设置颜色
    if tput colors >/dev/null 2>&1; then
        RESET="\033[0m"
        BORDER="\033[1;36m"  # 青色边框
        TEXT="\033[1;37m"    # 白色文字
    else
        RESET=""
        BORDER=""
        TEXT=""
    fi
    
    # 绘制边框的函数
    draw_border() {
        local width_full=$1
        local height=$2
        local top_margin=$3
        local left_margin_half=$4
        local border_color=$5
        local text_color=$6
        
        local area_width_half=$((width_full * 2))
        local horiz_count=$((width_full - 2))
        
        # 绘制顶边框
        printf "\033[%d;%dH" $((top_margin + 1)) $((left_margin_half + 1))
        printf "${border_color}┏"
        
        local i=0
        while [ $i -lt $horiz_count ]; do
            printf "━"
            i=$((i + 1))
        done
        
        printf "┓"
        
        # 绘制底边框
        printf "\033[%d;%dH" $((top_margin + height)) $((left_margin_half + 1))
        printf "${border_color}┗"
        
        i=0
        while [ $i -lt $horiz_count ]; do
            printf "━"
            i=$((i + 1))
        done
        
        printf "┛"
        
        # 绘制两侧边框
        local line=1
        while [ $line -lt $((height - 1)) ]; do
            printf "\033[%d;%dH" $((top_margin + 1 + line)) $((left_margin_half + 1))
            printf "${border_color}┃"
            
            local right_pos=$((left_margin_half + area_width_half - 1))
            printf "\033[%d;%dH" $((top_margin + 1 + line)) $right_pos
            printf "${border_color}┃"
            
            line=$((line + 1))
        done
    }
    
    # 绘制边框
    draw_border $AREA_WIDTH_FULL $AREA_HEIGHT $TOP_MARGIN $LEFT_MARGIN_HALF "$BORDER" "$TEXT"
    
    # 显示尺寸信息
    INFO_Y=$((TOP_MARGIN + 2))
    INFO_X=$((LEFT_MARGIN_HALF + 3))
    
    printf "\033[%d;%dH${TEXT}" $INFO_Y $INFO_X
    printf "终端尺寸: %d×%d" $WIDTH_HALF $HEIGHT
    
    printf "\033[%d;%dH${TEXT}" $((INFO_Y + 1)) $INFO_X
    printf "显示区域: %d×%d (4:3)" $AREA_WIDTH_FULL $AREA_HEIGHT
    
    # 显示比例示意图
    SAMPLE_Y=$((INFO_Y + 3))
    SAMPLE_X=$((LEFT_MARGIN_HALF + 3))
    
    printf "\033[%d;%dH${TEXT}" $SAMPLE_Y $SAMPLE_X
    printf "4:3比例示意图:"
    
    printf "\033[%d;%dH${TEXT}" $((SAMPLE_Y + 1)) $SAMPLE_X
    printf "┌────┬────┬────┬────┐"
    
    printf "\033[%d;%dH${TEXT}" $((SAMPLE_Y + 2)) $SAMPLE_X
    printf "│ 4  │    │    │    │"
    
    printf "\033[%d;%dH${TEXT}" $((SAMPLE_Y + 3)) $SAMPLE_X
    printf "├────┼────┼────┼────┤"
    
    printf "\033[%d;%dH${TEXT}" $((SAMPLE_Y + 4)) $SAMPLE_X
    printf "│    │    │    │    │"
    
    printf "\033[%d;%dH${TEXT}" $((SAMPLE_Y + 5)) $SAMPLE_X
    printf "├────┼────┼────┼────┤"
    
    printf "\033[%d;%dH${TEXT}" $((SAMPLE_Y + 6)) $SAMPLE_X
    printf "│ 3  │    │    │    │"
    
    printf "\033[%d;%dH${TEXT}" $((SAMPLE_Y + 7)) $SAMPLE_X
    printf "└────┴────┴────┴────┘"
    
    # 显示退出提示
    PROMPT_Y=$((HEIGHT - 1))
    printf "\033[%d;1H${TEXT}按 Ctrl-C 退出${RESET}" $PROMPT_Y
    
    # 移动光标到屏幕底部并隐藏
    printf "\033[%d;1H" $HEIGHT
    printf "\033[?25l"
    
    # 等待用户退出
    while true; do
        sleep 1
    fi
else
    # 直接返回窗口宽高（格式: WIDTH HEIGHT）
    echo "${AREA_WIDTH_FULL} ${AREA_HEIGHT}"
fi
