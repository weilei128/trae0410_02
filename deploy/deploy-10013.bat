@echo off
chcp 65001 >nul
echo ==========================================
echo  部署脚本 - 端口 10013 实例
echo ==========================================
echo.

set SERVER_IP=49.235.161.106
set SERVER_USER=root
set PORT=10013
set REMOTE_BASE=/opt/apps/port%PORT%

echo [1/6] 清理旧构建文件...
if exist "..\backend\target\*.jar" del /Q "..\backend\target\*.jar"
if exist "..\frontend\dist" rmdir /S /Q "..\frontend\dist"

echo [2/6] 打包后端 (Maven)...
cd ..\backend
call mvn clean package -DskipTests
if errorlevel 1 (
    echo 后端打包失败！
    exit /b 1
)

echo [3/6] 打包前端 (npm)...
cd ..\frontend
call npm run build
if errorlevel 1 (
    echo 前端打包失败！
    exit /b 1
)

echo [4/6] 创建远程目录结构...
ssh %SERVER_USER%@%SERVER_IP% "mkdir -p %REMOTE_BASE%/backend %REMOTE_BASE%/frontend %REMOTE_BASE%/logs"

echo [5/6] 上传后端 JAR 包...
for %%f in ("..\backend\target\*.jar") do (
    scp "%%f" %SERVER_USER%@%SERVER_IP%:%REMOTE_BASE%/backend/app-%PORT%.jar
)

echo [6/6] 上传前端 dist 目录...
scp -r "..\frontend\dist\*" %SERVER_USER%@%SERVER_IP%:%REMOTE_BASE%/frontend/

echo.
echo ==========================================
echo  上传完成！
echo  请在服务器上执行启动脚本：
echo  ssh %SERVER_USER%@%SERVER_IP%
echo  bash %REMOTE_BASE%/start.sh
echo ==========================================
