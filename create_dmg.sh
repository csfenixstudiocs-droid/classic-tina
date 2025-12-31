#!/bin/bash

# Classic Tina DMG 打包腳本
# 自動創建專業的 Mac 安裝檔

echo "🚀 開始打包 Classic Tina DMG..."

# 設定變數
APP_NAME="Classic Tina"
DMG_NAME="Classic_Tina_Installer"
VERSION="1.0.0"
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)"
BUILD_DIR="$SOURCE_DIR/build"
DMG_DIR="$BUILD_DIR/dmg"
RESOURCES_DIR="$SOURCE_DIR/resources"

# 清理舊的建置
echo "🧹 清理舊檔案..."
rm -rf "$BUILD_DIR"
mkdir -p "$DMG_DIR"
mkdir -p "$RESOURCES_DIR"

# 步驟 1: 使用 Automator 創建 App（需要手動完成）
echo "📱 準備 App Bundle..."

if [ ! -d "$SOURCE_DIR/$APP_NAME.app" ]; then
    echo "⚠️  找不到 $APP_NAME.app"
    echo "請先使用以下方法創建 App："
    echo ""
    echo "方法 1: 使用 Automator（推薦）"
    echo "  1. 打開 Automator"
    echo "  2. 新增 → 應用程式"
    echo "  3. 加入「執行 Shell 指令碼」動作"
    echo "  4. 貼上以下指令："
    echo "     open "$SOURCE_DIR/classic_tina_apple.html""
    echo "  5. 儲存為「$APP_NAME.app」到此資料夾"
    echo ""
    echo "方法 2: 使用預設方案（繼續打包 HTML 檔案）"
    read -p "按 Enter 繼續使用 HTML 檔案打包，或按 Ctrl+C 取消..."

    # 如果沒有 .app，就直接打包 HTML
    USE_HTML_ONLY=true
else
    USE_HTML_ONLY=false
    echo "✅ 找到 $APP_NAME.app"
fi

# 步驟 2: 複製檔案到 DMG 目錄
echo "📋 複製檔案..."

if [ "$USE_HTML_ONLY" = true ]; then
    # 只打包 HTML 檔案
    cp "$SOURCE_DIR/classic_tina_apple.html" "$DMG_DIR/"
    cp "$SOURCE_DIR/manifest.json" "$DMG_DIR/" 2>/dev/null || true
    cp "$SOURCE_DIR/sw.js" "$DMG_DIR/" 2>/dev/null || true
    cp "$SOURCE_DIR/README_Mac.md" "$DMG_DIR/使用說明.md" 2>/dev/null || true
    cp "$SOURCE_DIR/Mac安裝說明.md" "$DMG_DIR/" 2>/dev/null || true
else
    # 打包 .app
    cp -R "$SOURCE_DIR/$APP_NAME.app" "$DMG_DIR/"
    cp "$SOURCE_DIR/README_Mac.md" "$DMG_DIR/使用說明.md" 2>/dev/null || true
fi

# 創建應用程式資料夾的符號連結
echo "🔗 創建應用程式連結..."
ln -s /Applications "$DMG_DIR/Applications"

# 步驟 3: 創建背景圖片
echo "🎨 創建背景圖片..."
cat > "$RESOURCES_DIR/create_background.py" << 'PYTHON_SCRIPT'
from PIL import Image, ImageDraw, ImageFont
import os

# 創建 DMG 背景圖片
width, height = 600, 400
background_color = (253, 251, 249)  # Classic Tina 品牌色

# 創建圖片
img = Image.new('RGB', (width, height), background_color)
draw = ImageDraw.Draw(img)

# 繪製漸變效果
for i in range(height):
    shade = int(253 - (i / height) * 20)
    draw.line([(0, i), (width, i)], fill=(shade, shade-4, shade-8))

# 加入文字
try:
    # 嘗試使用系統字體
    title_font = ImageFont.truetype('/System/Library/Fonts/PingFang.ttc', 48)
    subtitle_font = ImageFont.truetype('/System/Library/Fonts/PingFang.ttc', 20)
except:
    title_font = ImageFont.load_default()
    subtitle_font = ImageFont.load_default()

# 標題
title = "Classic Tina"
title_bbox = draw.textbbox((0, 0), title, font=title_font)
title_width = title_bbox[2] - title_bbox[0]
draw.text(((width - title_width) / 2, 50), title, fill=(140, 123, 110), font=title_font)

# 副標題
subtitle = "婚紗管理系統"
subtitle_bbox = draw.textbbox((0, 0), subtitle, font=subtitle_font)
subtitle_width = subtitle_bbox[2] - subtitle_bbox[0]
draw.text(((width - subtitle_width) / 2, 120), subtitle, fill=(140, 123, 110), font=subtitle_font)

# 安裝說明
instruction = "將 Classic Tina 拖到 Applications 資料夾"
inst_bbox = draw.textbbox((0, 0), instruction, font=subtitle_font)
inst_width = inst_bbox[2] - inst_bbox[0]
draw.text(((width - inst_width) / 2, 320), instruction, fill=(140, 123, 110), font=subtitle_font)

# 儲存
output_path = os.path.join(os.path.dirname(__file__), 'background.png')
img.save(output_path)
print(f"✅ 背景圖片已創建: {output_path}")
PYTHON_SCRIPT

# 嘗試創建背景圖片（需要 Python 和 Pillow）
if command -v python3 >/dev/null 2>&1; then
    python3 -m pip install Pillow >/dev/null 2>&1
    python3 "$RESOURCES_DIR/create_background.py" 2>/dev/null || echo "⚠️  無法創建背景圖片，使用預設樣式"
else
    echo "⚠️  未安裝 Python 3，跳過背景圖片創建"
fi

# 步驟 4: 創建臨時 DMG
echo "📦 創建臨時 DMG..."
TEMP_DMG="$BUILD_DIR/temp.dmg"
hdiutil create -volname "$APP_NAME" -srcfolder "$DMG_DIR" -ov -format UDRW "$TEMP_DMG"

# 步驟 5: 掛載並設定 DMG
echo "🔧 設定 DMG 外觀..."
MOUNT_DIR="/Volumes/$APP_NAME"

# 卸載可能存在的舊掛載
hdiutil detach "$MOUNT_DIR" 2>/dev/null || true

# 掛載臨時 DMG
hdiutil attach "$TEMP_DMG" -mountpoint "$MOUNT_DIR"

# 等待掛載完成
sleep 2

# 設定 DMG 視窗外觀（使用 AppleScript）
osascript << EOF
tell application "Finder"
    tell disk "$APP_NAME"
        open
        set current view of container window to icon view
        set toolbar visible of container window to false
        set statusbar visible of container window to false

        set the bounds of container window to {400, 100, 1000, 550}

        set viewOptions to the icon view options of container window
        set arrangement of viewOptions to not arranged
        set icon size of viewOptions to 96
        set background picture of viewOptions to file ".background:background.png"

        -- 設定圖示位置
        if exists file "Classic Tina.app" then
            set position of item "Classic Tina.app" of container window to {150, 200}
        else
            set position of item "classic_tina_apple.html" of container window to {150, 200}
        end if
        set position of item "Applications" of container window to {450, 200}

        close
        open
        update without registering applications
        delay 2
    end tell
end tell
EOF

# 複製背景圖片（如果存在）
if [ -f "$RESOURCES_DIR/background.png" ]; then
    mkdir -p "$MOUNT_DIR/.background"
    cp "$RESOURCES_DIR/background.png" "$MOUNT_DIR/.background/"
fi

# 同步並卸載
sync
sleep 2
hdiutil detach "$MOUNT_DIR"

# 步驟 6: 轉換為壓縮格式
echo "🗜️  壓縮 DMG..."
FINAL_DMG="$SOURCE_DIR/${DMG_NAME}_v${VERSION}.dmg"
rm -f "$FINAL_DMG"
hdiutil convert "$TEMP_DMG" -format UDZO -imagekey zlib-level=9 -o "$FINAL_DMG"

# 清理
echo "🧹 清理臨時檔案..."
rm -rf "$BUILD_DIR"

# 完成
echo ""
echo "✅ DMG 創建成功！"
echo "📦 檔案位置: $FINAL_DMG"
echo ""
echo "📊 檔案大小: $(du -h "$FINAL_DMG" | cut -f1)"
echo ""
echo "🎉 現在您可以："
echo "  1. 雙擊測試 DMG"
echo "  2. 分發給其他 Mac 用戶"
echo "  3. 上傳到網站供下載"
echo ""
