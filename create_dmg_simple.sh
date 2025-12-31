#!/bin/bash

# Classic Tina 簡易 DMG 打包腳本
# 快速創建 DMG 安裝檔

echo "🚀 Classic Tina 簡易 DMG 打包"
echo ""

# 設定
APP_NAME="Classic Tina"
VERSION="1.0.0"
SOURCE_DIR="$(cd "$(dirname "$0")" && pwd)"
OUTPUT_DMG="$SOURCE_DIR/Classic_Tina_Installer_v${VERSION}.dmg"
TEMP_DIR="$SOURCE_DIR/dmg_temp"

# 清理
rm -rf "$TEMP_DIR"
rm -f "$OUTPUT_DMG"
mkdir -p "$TEMP_DIR"

echo "📋 複製檔案..."

# 複製所有需要的檔案
cp "$SOURCE_DIR/classic_tina_apple.html" "$TEMP_DIR/" 2>/dev/null || echo "⚠️  找不到 classic_tina_apple.html"
cp "$SOURCE_DIR/manifest.json" "$TEMP_DIR/" 2>/dev/null
cp "$SOURCE_DIR/sw.js" "$TEMP_DIR/" 2>/dev/null
cp "$SOURCE_DIR/README_Mac.md" "$TEMP_DIR/使用說明.md" 2>/dev/null
cp "$SOURCE_DIR/Mac安裝說明.md" "$TEMP_DIR/" 2>/dev/null

# 如果有 .app，也複製
if [ -d "$SOURCE_DIR/$APP_NAME.app" ]; then
    echo "✅ 找到 $APP_NAME.app，加入打包"
    cp -R "$SOURCE_DIR/$APP_NAME.app" "$TEMP_DIR/"
fi

# 創建應用程式連結
echo "🔗 創建 Applications 連結..."
ln -s /Applications "$TEMP_DIR/Applications"

# 創建 DMG
echo "📦 創建 DMG..."
hdiutil create -volname "$APP_NAME" -srcfolder "$TEMP_DIR" -ov -format UDZO "$OUTPUT_DMG"

# 清理
rm -rf "$TEMP_DIR"

# 完成
if [ -f "$OUTPUT_DMG" ]; then
    echo ""
    echo "✅ 完成！"
    echo "📦 DMG 位置: $OUTPUT_DMG"
    echo "📊 大小: $(du -h "$OUTPUT_DMG" | cut -f1)"
    echo ""
    echo "🎉 您可以："
    echo "  • 雙擊測試 DMG"
    echo "  • 分發給其他人"
    echo "  • AirDrop 傳送"
    echo ""
else
    echo "❌ 創建失敗"
    exit 1
fi
