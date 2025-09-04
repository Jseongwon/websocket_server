@echo off
echo 🚀 로컬 WebSocket 서버 실행 (Docker 없이)

REM PostgreSQL이 설치되어 있는지 확인
where psql >nul 2>&1
if %errorlevel% neq 0 (
    echo ❌ PostgreSQL이 설치되어 있지 않습니다.
    echo 📥 PostgreSQL 설치: https://www.postgresql.org/download/windows/
    echo 또는 Docker로 PostgreSQL만 실행: docker run -d -p 5432:5432 -e POSTGRES_PASSWORD=password postgres:15
    pause
    exit /b 1
)

REM 환경 변수 설정
set PORT=8080
set VERSION=1.0.0
set HEARTBEAT_INTERVAL=30s
set DATABASE_URL=postgres://postgres:password@localhost:5432/websocket_db?sslmode=disable

echo 📦 Go 애플리케이션 빌드 중...
go build -o server.exe ./cmd/server
if %errorlevel% neq 0 (
    echo ❌ 빌드 실패
    pause
    exit /b 1
)

echo ✅ 빌드 완료
echo 🌐 서버 시작: http://localhost:8080
echo 🧪 테스트: 브라우저에서 test-client.html 열기
echo 🛑 종료: Ctrl+C

REM 서버 실행
server.exe

pause
