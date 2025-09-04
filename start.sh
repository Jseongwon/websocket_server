#!/bin/bash

echo "🚀 WebSocket 서버 테스트 환경 시작"

# Docker Compose로 모든 서비스 시작
echo "📦 Docker 서비스 시작 중..."
docker-compose up -d

# 서비스가 준비될 때까지 대기
echo "⏳ 서비스 준비 대기 중..."
sleep 10

# 서버 상태 확인
echo "🔍 서버 상태 확인 중..."
for port in 8081 8082 8083; do
    if curl -s http://localhost:$port/health > /dev/null; then
        echo "✅ 서버 $port: 정상"
    else
        echo "❌ 서버 $port: 오류"
    fi
done

echo ""
echo "🎉 테스트 환경이 준비되었습니다!"
echo ""
echo "📋 사용 가능한 엔드포인트:"
echo "  - 로드밸런서: http://localhost:8080"
echo "  - 서버 1: http://localhost:8081"
echo "  - 서버 2: http://localhost:8082"
echo "  - 서버 3: http://localhost:8083"
echo ""
echo "🧪 테스트 방법:"
echo "  1. 브라우저에서 test-client.html 열기"
echo "  2. Python 테스트: python test_websocket.py --test load --users 10"
echo "  3. 로그 확인: docker-compose logs -f"
echo ""
echo "🛑 종료하려면: docker-compose down"
