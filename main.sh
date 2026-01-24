#!/bin/sh

# main.sh - Part.0 手书播放前的准备工作
# 功能：检测终端分辨率、自动校验、用户确认、锁定分辨率

# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# 定义分辨率变量（将被锁定）
RES_WIDTH=0
RES_HEIGHT=0
RES_TOP_MARGIN=0
RES_LEFT_MARGIN_HALF=0

# 检查是否在终端中运行
if [ ! -t 0 ] || [ ! -t 1 ]; then
    echo "ERROR: 未在终端中运行" >&2
    exit 1
fi

# 获取终端尺寸
if ! stty size 2>/dev/null; then
    echo "ERROR: 无法获取终端尺寸" >&2
    exit 1
fi

set -- $(stty size)
TERMINAL_HEIGHT=$1
TERMINAL_WIDTH_HALF=$2

# ========== 集成分辨率检测功能 ==========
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
AREA_INFO=$(calculate_43_area $TERMINAL_WIDTH_HALF $TERMINAL_HEIGHT)

if [ "$AREA_INFO" = "ERROR" ]; then
    clear
    printf "\033[%d;%dH" $((TERMINAL_HEIGHT/2)) $(((TERMINAL_WIDTH_HALF-40)/2))
    printf "\033[1;31mERROR: 无法获取分辨率或终端尺寸不足\033[0m"
    printf "\033[%d;%dH" $((TERMINAL_HEIGHT/2+1)) $(((TERMINAL_WIDTH_HALF-30)/2))
    printf "最小要求: 40×30 字符"
    printf "\033[%d;%dH" $((TERMINAL_HEIGHT/2+2)) $(((TERMINAL_WIDTH_HALF-20)/2))
    printf "当前尺寸: %d×%d" $TERMINAL_WIDTH_HALF $TERMINAL_HEIGHT
    printf "\033[%d;1H" $((TERMINAL_HEIGHT + 1))
    exit 1
fi

# 解析分辨率数据
RES_WIDTH=$(echo "$AREA_INFO" | awk '{print $1}')
RES_HEIGHT=$(echo "$AREA_INFO" | awk '{print $2}')

# 计算居中位置
RES_TOP_MARGIN=$(((TERMINAL_HEIGHT - RES_HEIGHT) / 2))
RES_LEFT_MARGIN_HALF=$(((TERMINAL_WIDTH_HALF - RES_WIDTH * 2) / 2))

# 清屏并隐藏光标
clear
printf "\033[?25l"

# 捕获信号，确保退出前恢复终端状态
trap 'printf "\033[?25h\033[0m\033[H"; exit' INT TERM

# 设置颜色
if tput colors >/dev/null 2>&1; then
    RESET="\033[0m"
    TEXT="\033[1;37m"    # 白色文字
    PROMPT="\033[1;36m"  # 青色提示
    GRAY="\033[1;30m"    # 灰色（用于轮廓）
else
    RESET=""
    TEXT=""
    PROMPT=""
    GRAY=""
fi

# ========== 绘制灰色方块轮廓 ==========
draw_gray_outline() {
    local width_full=$1
    local height=$2
    local top_margin=$3
    local left_margin_half=$4
    
    local area_width_half=$((width_full * 2))
    
    # 绘制顶边
    printf "\033[%d;%dH" $((top_margin + 1)) $((left_margin_half + 1))
    printf "${GRAY}"
    local i=0
    while [ $i -lt $area_width_half ]; do
        printf "▀"
        i=$((i + 1))
    done
    
    # 绘制底边
    printf "\033[%d;%dH" $((top_margin + height)) $((left_margin_half + 1))
    printf "${GRAY}"
    i=0
    while [ $i -lt $area_width_half ]; do
        printf "▄"
        i=$((i + 1))
    done
    
    # 绘制两侧边
    local line=2
    while [ $line -lt $height ]; do
        # 左边
        printf "\033[%d;%dH" $((top_margin + line)) $((left_margin_half + 1))
        printf "${GRAY}█"
        
        # 右边
        printf "\033[%d;%dH" $((top_margin + line)) $((left_margin_half + area_width_half))
        printf "${GRAY}█"
        
        line=$((line + 1))
    done
    
    printf "${RESET}"
}

# 绘制灰色轮廓
draw_gray_outline $RES_WIDTH $RES_HEIGHT $RES_TOP_MARGIN $RES_LEFT_MARGIN_HALF

# 计算显示位置（居中）
TITLE_Y=$((RES_TOP_MARGIN + RES_HEIGHT / 2 - 2))
INFO_Y=$((RES_TOP_MARGIN + RES_HEIGHT / 2))
PROMPT_Y=$((RES_TOP_MARGIN + RES_HEIGHT / 2 + 2))

# 计算文字居中位置（考虑中文字符宽度）
TITLE_TEXT="Part.0 - 手书播放准备"
TITLE_WIDTH=${#TITLE_TEXT}
TITLE_X=$((RES_LEFT_MARGIN_HALF + RES_WIDTH * 2 / 2 - TITLE_WIDTH / 2))

INFO_TEXT="显示区域: ${RES_WIDTH}×${RES_HEIGHT} (4:3)"
INFO_WIDTH=${#INFO_TEXT}
INFO_X=$((RES_LEFT_MARGIN_HALF + RES_WIDTH * 2 / 2 - INFO_WIDTH / 2))

PROMPT_TEXT="是否继续？[Y/n]"
PROMPT_WIDTH=${#PROMPT_TEXT}
PROMPT_X=$((RES_LEFT_MARGIN_HALF + RES_WIDTH * 2 / 2 - PROMPT_WIDTH / 2))

# 显示标题
printf "\033[%d;%dH${TEXT}%s${RESET}" $TITLE_Y $TITLE_X "$TITLE_TEXT"

# 显示分辨率信息
printf "\033[%d;%dH${TEXT}%s${RESET}" $INFO_Y $INFO_X "$INFO_TEXT"

# 显示确认提示
printf "\033[%d;%dH${PROMPT}%s${RESET}" $PROMPT_Y $PROMPT_X "$PROMPT_TEXT"

# 读取用户输入
printf "\033[?25h"  # 显示光标以便输入
read -r user_input
printf "\033[?25l"  # 再次隐藏光标

# 处理用户输入
case "$user_input" in
    [Yy]|"")
        # 用户确认继续 - 清除轮廓
        clear
        
        # 此时分辨率已锁定在变量中：
        # RES_WIDTH: 显示区域宽度（全角字符数）
        # RES_HEIGHT: 显示区域高度（行数）
        # RES_TOP_MARGIN: 上边距（行数）
        # RES_LEFT_MARGIN_HALF: 左边距（半角字符数）
        # 所有后续内容应在此区域内居中显示
        
        # 调用 Part.1 前奏动画
        if [ -f "$SCRIPT_DIR/part1_functions.sh" ]; then
            # 导入 Part1 函数库
            . "$SCRIPT_DIR/part1_functions.sh"
            
            # 调用 Part1 主函数，传递分辨率参数
            part1_main "$RES_WIDTH" "$RES_HEIGHT" "$RES_TOP_MARGIN" "$RES_LEFT_MARGIN_HALF"
        else
            printf "\033[%d;%dH${TEXT}Part.1 功能未找到${RESET}" $((TERMINAL_HEIGHT/2)) $(((TERMINAL_WIDTH_HALF-20)/2))
            sleep 1
        fi
        
        # 等待3.900秒后进入 Part.2
        sleep 3.9
        
        # 调用 Part.2 歌词展示
        if [ -f "$SCRIPT_DIR/part2_functions.sh" ]; then
            # 导入 Part2 函数库
            . "$SCRIPT_DIR/part2_functions.sh"
            
            # 调用 Part2 主函数，传递分辨率参数
            part2_main "$RES_WIDTH" "$RES_HEIGHT" "$RES_TOP_MARGIN" "$RES_LEFT_MARGIN_HALF"
        else
            printf "\033[?25h\033[0m\033[H"
            exit 0
        fi
        
        printf "\033[?25h\033[0m\033[H"
        exit 0
        ;;
    [Nn])
        # 用户拒绝继续 - 清除轮廓
        clear
        printf "\033[%d;%dH${TEXT}用户取消，程序退出${RESET}" $((TERMINAL_HEIGHT/2)) $(((TERMINAL_WIDTH_HALF-20)/2))
        sleep 1
        printf "\033[?25h\033[0m\033[H"
        exit 0
        ;;
    *)
        # 无效输入 - 清除轮廓
        clear
        printf "\033[%d;%dH${TEXT}无效输入，程序退出${RESET}" $((TERMINAL_HEIGHT/2)) $(((TERMINAL_WIDTH_HALF-20)/2))
        sleep 1
        printf "\033[?25h\033[0m\033[H"
        exit 1
        ;;
esac