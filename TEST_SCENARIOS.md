# WebSocket 서버 테스트 시나리오

이 문서는 멀티 서버 WebSocket 애플리케이션의 다양한 테스트 시나리오를 설명합니다.

## 🏗️ 인프라 구성

### Docker Compose 구성
- **PostgreSQL**: 메인 데이터베이스
- **WebSocket 서버 3개**: 포트 8081, 8082, 8083
- **Nginx 로드밸런서**: 포트 8080 (선택사항)

## 🚀 시작하기

### 1. 전체 시스템 시작
```bash
# 모든 서비스 시작 (PostgreSQL + 3개 서버 + Nginx)
docker-compose up -d

# 로그 확인
docker-compose logs -f

# 서비스 상태 확인
docker-compose ps
```

### 2. 개별 서버 시작 (개발용)
```bash
# PostgreSQL만 시작
docker-compose up -d postgres

# 로컬에서 서버 실행
go run ./cmd/server
```

## 🧪 테스트 시나리오

### 시나리오 1: 기본 연결 테스트

#### 목적
WebSocket 연결이 정상적으로 작동하는지 확인

#### 실행 방법
1. **HTML 클라이언트 사용**:
   ```bash
   # 브라우저에서 test-client.html 열기
   open test-client.html
   ```

2. **수동 테스트**:
   - 서버 1에 연결: `ws://localhost:8081/ws?user_id=user1&channel=room1`
   - 서버 2에 연결: `ws://localhost:8082/ws?user_id=user2&channel=room1`
   - 서버 3에 연결: `ws://localhost:8083/ws?user_id=user3&channel=room1`

#### 예상 결과
- 각 서버에 정상적으로 연결됨
- 연결 상태가 데이터베이스에 기록됨
- 하트비트가 정상 작동함

### 시나리오 2: 브로드캐스트 테스트

#### 목적
다양한 브로드캐스트 타입이 정상 작동하는지 확인

#### 실행 방법
```bash
# Python 테스트 스크립트 실행
python test_websocket.py --test broadcast --url ws://localhost:8080
```

#### 테스트 케이스
1. **전체 브로드캐스트**: 모든 연결된 사용자에게 메시지 전송
2. **채널 브로드캐스트**: 특정 채널의 사용자들에게만 메시지 전송
3. **사용자별 메시지**: 특정 사용자에게만 메시지 전송

#### 예상 결과
- 각 브로드캐스트 타입이 올바른 대상에게만 전달됨
- PostgreSQL NOTIFY/LISTEN이 정상 작동함

### 시나리오 3: 부하 테스트

#### 목적
여러 사용자가 동시에 연결했을 때의 성능 및 안정성 확인

#### 실행 방법
```bash
# 50명 사용자, 2분간 테스트
python test_websocket.py --test load --users 50 --duration 120 --url ws://localhost:8080
```

#### 테스트 케이스
1. **동시 연결**: 50명의 사용자가 동시에 연결
2. **메시지 전송**: 랜덤한 간격으로 메시지 전송
3. **연결 유지**: 2분간 연결 상태 유지

#### 예상 결과
- 모든 연결이 안정적으로 유지됨
- 메시지 손실 없이 전달됨
- 서버 리소스 사용량이 적절함

### 시나리오 4: 서버 장애 복구 테스트

#### 목적
서버 중단 시 다른 서버로의 트래픽 분산 확인

#### 실행 방법
1. **초기 상태**: 모든 서버 실행
2. **서버 중단**: 서버 1 중단
   ```bash
   docker-compose stop websocket-server-1
   ```
3. **연결 테스트**: 기존 연결들이 다른 서버로 이동하는지 확인
4. **서버 복구**: 서버 1 재시작
   ```bash
   docker-compose start websocket-server-1
   ```

#### 예상 결과
- 서버 중단 시 기존 연결이 정상적으로 처리됨
- 새로운 연결이 다른 서버로 분산됨
- 서버 복구 후 정상 작동함

### 시나리오 5: 로드밸런서 테스트

#### 목적
Nginx 로드밸런서를 통한 트래픽 분산 확인

#### 실행 방법
1. **로드밸런서를 통한 연결**:
   ```bash
   # 로드밸런서 URL 사용
   python test_websocket.py --test load --users 30 --url ws://localhost:8080
   ```

2. **연결 분산 확인**:
   ```bash
   # 각 서버의 연결 수 확인
   curl http://localhost:8081/health
   curl http://localhost:8082/health
   curl http://localhost:8083/health
   ```

#### 예상 결과
- 연결이 여러 서버에 고르게 분산됨
- 로드밸런서가 정상 작동함

### 시나리오 6: 데이터베이스 연동 테스트

#### 목적
PostgreSQL과의 연동이 정상 작동하는지 확인

#### 실행 방법
```bash
# PostgreSQL에 직접 접속
docker-compose exec postgres psql -U postgres -d websocket_db

# 연결 상태 확인
SELECT * FROM ws_connection WHERE status = 'connected';

# 서버 인스턴스 확인
SELECT * FROM ws_server_instance;

# 하트비트 확인
SELECT instance_id, last_heartbeat_at, 
       now() - last_heartbeat_at as time_since_heartbeat 
FROM ws_server_instance;
```

#### 예상 결과
- 연결 정보가 정확히 기록됨
- 하트비트가 정상적으로 업데이트됨
- 연결 해제 시 상태가 올바르게 변경됨

## 🔧 고급 테스트

### 시나리오 7: 메모리 누수 테스트

#### 목적
장시간 실행 시 메모리 누수가 없는지 확인

#### 실행 방법
```bash
# 24시간 부하 테스트
python test_websocket.py --test load --users 100 --duration 86400 --url ws://localhost:8080

# 메모리 사용량 모니터링
docker stats
```

### 시나리오 8: 네트워크 불안정성 테스트

#### 목적
네트워크 지연이나 불안정 상황에서의 동작 확인

#### 실행 방법
```bash
# 네트워크 지연 시뮬레이션 (Linux/macOS)
sudo tc qdisc add dev lo root netem delay 100ms

# 테스트 실행
python test_websocket.py --test load --users 20 --duration 300

# 지연 제거
sudo tc qdisc del dev lo root
```

## 📊 모니터링 및 메트릭

### 서버 상태 확인
```bash
# 모든 서비스 상태
docker-compose ps

# 서버 로그
docker-compose logs websocket-server-1
docker-compose logs websocket-server-2
docker-compose logs websocket-server-3

# 데이터베이스 로그
docker-compose logs postgres
```

### 성능 메트릭
- **연결 수**: 동시 연결된 WebSocket 수
- **메시지 처리량**: 초당 처리되는 메시지 수
- **응답 시간**: 메시지 전송부터 수신까지의 시간
- **메모리 사용량**: 서버별 메모리 사용량
- **CPU 사용량**: 서버별 CPU 사용량

## 🐛 문제 해결

### 일반적인 문제들

1. **연결 실패**
   - 포트가 이미 사용 중인지 확인
   - 방화벽 설정 확인
   - 서버가 실행 중인지 확인

2. **메시지 전달 실패**
   - 데이터베이스 연결 상태 확인
   - NOTIFY/LISTEN 설정 확인
   - 네트워크 연결 상태 확인

3. **성능 문제**
   - 서버 리소스 사용량 확인
   - 데이터베이스 성능 확인
   - 네트워크 대역폭 확인

### 로그 분석
```bash
# 실시간 로그 모니터링
docker-compose logs -f --tail=100

# 특정 서비스 로그만 보기
docker-compose logs -f websocket-server-1

# 오류 로그만 필터링
docker-compose logs | grep ERROR
```

## 📝 테스트 결과 기록

각 테스트 시나리오 실행 후 다음 정보를 기록하세요:

- **테스트 일시**: YYYY-MM-DD HH:MM:SS
- **테스트 환경**: 서버 수, 사용자 수, 지속 시간
- **결과**: 성공/실패, 오류 메시지
- **성능 지표**: 연결 수, 메시지 처리량, 응답 시간
- **발견된 문제**: 버그나 성능 이슈
- **개선 사항**: 향후 개선이 필요한 부분

이 테스트 시나리오를 통해 WebSocket 서버의 안정성과 성능을 종합적으로 검증할 수 있습니다.
