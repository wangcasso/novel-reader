@echo off
chcp 65001 >nul
echo ========================================
echo    🔧 小说阅读器 - 系统诊断工具
echo ========================================
echo.

cd /d "%~dp0"
echo 当前目录：%CD%
echo.

echo === 系统信息 ===
echo.

echo [1/5] 检查 Node.js...
where node >nul 2>nul
if errorlevel 1 (
    echo ❌ Node.js 未安装
) else (
    echo ✅ Node.js 已安装
    node --version
)
echo.

echo [2/5] 检查 npm...
where npm >nul 2>nul
if errorlevel 1 (
    echo ❌ npm 未安装
) else (
    echo ✅ npm 已安装
    npm --version
)
echo.

echo [3/5] 检查 package.json...
if exist "package.json" (
    echo ✅ package.json 存在
) else (
    echo ❌ package.json 不存在
)
echo.

echo [4/5] 检查 node_modules...
if exist "node_modules\" (
    echo ✅ node_modules 存在
    echo 已安装的依赖包数量：
    dir /b node_modules | find /c /v ""
) else (
    echo ❌ node_modules 不存在（需要运行 npm install）
)
echo.

echo [5/5] 检查必要文件...
if exist "src\components\NovelReader.vue" (
    echo ✅ NovelReader.vue 存在
) else (
    echo ❌ NovelReader.vue 不存在
)
if exist "index.html" (
    echo ✅ index.html 存在
) else (
    echo ❌ index.html 不存在
)
echo.

echo ========================================
echo 诊断完成！
echo ========================================
echo.

REM 给出建议
if not exist "node_modules\" (
    echo 💡 建议：运行 "npm install" 安装依赖
    echo.
)

if exist "node_modules\" (
    if exist "package.json" (
        echo 💡 提示：可以运行 "npm run dev" 启动项目
        echo.
    )
)

pause
