#!/usr/bin/env python3
"""
WebSocket 서버 테스트 스크립트
여러 클라이언트를 시뮬레이션하여 부하 테스트를 수행합니다.
"""

import asyncio
import websockets
import json
import requests
import time
import random
from typing import List, Dict
import argparse

class WebSocketTester:
    def __init__(self, base_url: str = "ws://localhost:8080"):
        self.base_url = base_url
        self.http_url = base_url.replace("ws://", "http://")
        self.connections: List[websockets.WebSocketServerProtocol] = []
        self.stats = {
            "connected": 0,
            "disconnected": 0,
            "messages_sent": 0,
            "messages_received": 0,
            "errors": 0
        }

    async def create_connection(self, user_id: str, channel: str = None) -> websockets.WebSocketServerProtocol:
        """WebSocket 연결 생성"""
        url = f"{self.base_url}/ws?user_id={user_id}"
        if channel:
            url += f"&channel={channel}"
        
        try:
            ws = await websockets.connect(url)
            self.connections.append(ws)
            self.stats["connected"] += 1
            print(f"✅ 연결됨: {user_id} (채널: {channel or '없음'})")
            return ws
        except Exception as e:
            print(f"❌ 연결 실패: {user_id} - {e}")
            self.stats["errors"] += 1
            return None

    async def send_message(self, message_type: str, message: str, user_id: str = None, channel: str = None):
        """HTTP POST로 메시지 전송"""
        payload = {
            "type": message_type,
            "message": {"text": message}
        }
        
        if user_id:
            payload["user_id"] = user_id
        if channel:
            payload["channel"] = channel

        try:
            response = requests.post(f"{self.http_url}/send", json=payload, timeout=5)
            if response.status_code == 200:
                self.stats["messages_sent"] += 1
                print(f"📤 메시지 전송됨: {message_type} - {message}")
            else:
                print(f"❌ 메시지 전송 실패: {response.status_code}")
                self.stats["errors"] += 1
        except Exception as e:
            print(f"❌ 메시지 전송 오류: {e}")
            self.stats["errors"] += 1

    async def listen_messages(self, ws: websockets.WebSocketServerProtocol, user_id: str):
        """WebSocket 메시지 수신"""
        try:
            async for message in ws:
                self.stats["messages_received"] += 1
                print(f"📥 {user_id} 메시지 수신: {message}")
        except websockets.exceptions.ConnectionClosed:
            print(f"🔌 {user_id} 연결 해제됨")
            self.stats["disconnected"] += 1
        except Exception as e:
            print(f"❌ {user_id} 수신 오류: {e}")
            self.stats["errors"] += 1

    async def simulate_user(self, user_id: str, channel: str = None, duration: int = 60):
        """사용자 시뮬레이션"""
        ws = await self.create_connection(user_id, channel)
        if not ws:
            return

        # 메시지 수신 태스크 시작
        listen_task = asyncio.create_task(self.listen_messages(ws, user_id))

        # 메시지 전송 시뮬레이션
        start_time = time.time()
        while time.time() - start_time < duration:
            await asyncio.sleep(random.uniform(1, 5))  # 1-5초 간격
            
            # 랜덤하게 메시지 전송
            if random.random() < 0.3:  # 30% 확률로 메시지 전송
                message_types = ["all", "channel", "user"]
                message_type = random.choice(message_types)
                message = f"Hello from {user_id} at {time.strftime('%H:%M:%S')}"
                
                if message_type == "user":
                    target_user = f"user{random.randint(1, 10)}"
                    await self.send_message(message_type, message, target_user)
                elif message_type == "channel":
                    target_channel = f"room{random.randint(1, 3)}"
                    await self.send_message(message_type, message, channel=target_channel)
                else:
                    await self.send_message(message_type, message)

        # 정리
        listen_task.cancel()
        await ws.close()
        print(f"👋 {user_id} 시뮬레이션 종료")

    async def load_test(self, num_users: int = 10, duration: int = 60):
        """부하 테스트 실행"""
        print(f"🚀 부하 테스트 시작: {num_users}명 사용자, {duration}초 동안")
        
        # 사용자 시뮬레이션 태스크 생성
        tasks = []
        for i in range(1, num_users + 1):
            user_id = f"user{i}"
            channel = f"room{(i % 3) + 1}"  # 3개 채널에 분산
            task = asyncio.create_task(self.simulate_user(user_id, channel, duration))
            tasks.append(task)
            
            # 연결 간격 조절 (너무 빠르게 연결하지 않도록)
            await asyncio.sleep(0.1)

        # 모든 태스크 완료 대기
        await asyncio.gather(*tasks, return_exceptions=True)
        
        # 통계 출력
        print("\n📊 테스트 완료 - 통계:")
        print(f"  연결됨: {self.stats['connected']}")
        print(f"  연결 해제됨: {self.stats['disconnected']}")
        print(f"  메시지 전송: {self.stats['messages_sent']}")
        print(f"  메시지 수신: {self.stats['messages_received']}")
        print(f"  오류: {self.stats['errors']}")

    async def test_broadcast(self):
        """브로드캐스트 테스트"""
        print("📡 브로드캐스트 테스트 시작")
        
        # 여러 사용자 연결
        users = []
        for i in range(1, 6):
            user_id = f"broadcast_user{i}"
            channel = f"test_room"
            ws = await self.create_connection(user_id, channel)
            if ws:
                users.append((ws, user_id))
                asyncio.create_task(self.listen_messages(ws, user_id))

        await asyncio.sleep(2)  # 연결 안정화 대기

        # 전체 브로드캐스트 테스트
        print("📢 전체 브로드캐스트 테스트")
        await self.send_message("all", "Hello everyone! This is a broadcast message.")
        await asyncio.sleep(2)

        # 채널 브로드캐스트 테스트
        print("📢 채널 브로드캐스트 테스트")
        await self.send_message("channel", "Hello test_room!", channel="test_room")
        await asyncio.sleep(2)

        # 사용자별 메시지 테스트
        print("📢 사용자별 메시지 테스트")
        await self.send_message("user", "Hello specific user!", user_id="broadcast_user1")
        await asyncio.sleep(2)

        # 연결 정리
        for ws, user_id in users:
            await ws.close()
            print(f"👋 {user_id} 연결 해제")

    def check_server_health(self):
        """서버 상태 확인"""
        try:
            response = requests.get(f"{self.http_url}/health", timeout=5)
            if response.status_code == 200:
                data = response.json()
                print(f"✅ 서버 상태: {data}")
                return True
            else:
                print(f"❌ 서버 상태 불량: {response.status_code}")
                return False
        except Exception as e:
            print(f"❌ 서버 상태 확인 실패: {e}")
            return False

async def main():
    parser = argparse.ArgumentParser(description="WebSocket 서버 테스트")
    parser.add_argument("--url", default="ws://localhost:8080", help="WebSocket 서버 URL")
    parser.add_argument("--users", type=int, default=10, help="테스트 사용자 수")
    parser.add_argument("--duration", type=int, default=60, help="테스트 지속 시간 (초)")
    parser.add_argument("--test", choices=["load", "broadcast", "health"], default="load", help="테스트 타입")
    
    args = parser.parse_args()
    
    tester = WebSocketTester(args.url)
    
    if args.test == "health":
        tester.check_server_health()
    elif args.test == "broadcast":
        await tester.test_broadcast()
    elif args.test == "load":
        if not tester.check_server_health():
            print("❌ 서버가 응답하지 않습니다. 서버를 먼저 시작하세요.")
            return
        await tester.load_test(args.users, args.duration)

if __name__ == "__main__":
    asyncio.run(main())
