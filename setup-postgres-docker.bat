@echo off
echo 🐳 PostgreSQL Docker 컨테이너 설정

REM Docker가 실행 중인지 확인
docker --version >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ Docker가 실행되지 않았습니다.
    echo 1. Docker Desktop을 시작하세요
    echo 2. 시스템을 재시작하세요
    echo 3. 이 스크립트를 다시 실행하세요
    pause
    exit /b 1
)

echo 📦 PostgreSQL 컨테이너 시작 중...
docker run -d ^
  --name websocket-postgres ^
  -e POSTGRES_DB=websocket_db ^
  -e POSTGRES_USER=postgres ^
  -e POSTGRES_PASSWORD=password ^
  -p 5432:5432 ^
  postgres:15-alpine

if %errorlevel% neq 0 (
    echo ❌ PostgreSQL 컨테이너 시작 실패
    pause
    exit /b 1
)

echo ⏳ PostgreSQL 시작 대기 중...
timeout /t 10 /nobreak > nul

echo 📋 데이터베이스 스키마 설정 중...
docker exec -i websocket-postgres psql -U postgres -d websocket_db < schema.sql

if %errorlevel% neq 0 (
    echo ⚠️ 스키마 설정 실패 (수동으로 실행하세요)
    echo docker exec -it websocket-postgres psql -U postgres -d websocket_db
    echo 그 다음 schema.sql 내용을 복사해서 실행하세요
) else (
    echo ✅ 스키마 설정 완료
)

echo.
echo 🎉 PostgreSQL 설정 완료!
echo 📊 데이터베이스: postgresql://postgres:password@localhost:5432/websocket_db
echo 🧪 이제 run-local.bat을 실행하세요
echo.
echo 🛑 PostgreSQL 중지: docker stop websocket-postgres
echo 🗑️ PostgreSQL 삭제: docker rm websocket-postgres
pause
