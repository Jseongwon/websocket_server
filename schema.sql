CREATE DATABASE wsdb;

-- (선택) UUID 생성용 익스텐션: 둘 중 하나 사용하세요.
-- pgcrypto의 gen_random_uuid()
CREATE EXTENSION IF NOT EXISTS pgcrypto;
-- 또는 uuid-ossp의 uuid_generate_v4()
-- CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 상태 ENUM (이미 있으면 무시)
DO $$
BEGIN
  CREATE TYPE ws_conn_status AS ENUM ('connected', 'disconnected');
EXCEPTION
  WHEN duplicate_object THEN NULL;
END$$;

-- 서버 인스턴스 테이블
CREATE TABLE IF NOT EXISTS ws_server_instance (
  instance_id        uuid PRIMARY KEY DEFAULT gen_random_uuid(), -- 또는 uuid_generate_v4()
  host               text NOT NULL,
  pid                integer,
  version            text,
  started_at         timestamptz NOT NULL DEFAULT now(),
  last_heartbeat_at  timestamptz NOT NULL DEFAULT now()
);

-- 개별 WebSocket 연결 테이블
CREATE TABLE IF NOT EXISTS ws_connection (
  conn_id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),     -- 또는 uuid_generate_v4()
  user_id         text NOT NULL,
  instance_id     uuid NOT NULL REFERENCES ws_server_instance(instance_id) ON DELETE CASCADE,
  remote_addr     inet,
  channel         text,
  status          ws_conn_status NOT NULL DEFAULT 'connected',
  connected_at    timestamptz NOT NULL DEFAULT now(),
  last_pong_at    timestamptz,
  disconnected_at timestamptz
);

-- 일반 인덱스
CREATE INDEX IF NOT EXISTS idx_ws_connection_user      ON ws_connection(user_id);
CREATE INDEX IF NOT EXISTS idx_ws_connection_instance  ON ws_connection(instance_id);
CREATE INDEX IF NOT EXISTS idx_ws_connection_status    ON ws_connection(status);
CREATE INDEX IF NOT EXISTS idx_ws_connection_channel   ON ws_connection(channel);

-- (권장) 자주 쓰는 조회 패턴에 맞춘 복합/부분 인덱스
-- 특정 유저의 현재 연결만 빠르게 찾고 싶을 때
CREATE INDEX IF NOT EXISTS idx_ws_user_connected
  ON ws_connection(user_id)
  WHERE status = 'connected';

-- 채널 팬아웃 시 현재 연결만 빠르게 찾고 싶을 때
CREATE INDEX IF NOT EXISTS idx_ws_channel_connected
  ON ws_connection(channel)
  WHERE status = 'connected';