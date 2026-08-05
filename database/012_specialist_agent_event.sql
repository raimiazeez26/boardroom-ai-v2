CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS audit;
CREATE TABLE IF NOT EXISTS audit.specialist_agent_events (specialist_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),workflow_execution_id TEXT,request_id TEXT,conversation_id TEXT,retrieval_event_id UUID,agent_name TEXT NOT NULL,agent_role TEXT NOT NULL,query_text TEXT NOT NULL,response_style TEXT NOT NULL,answer_text TEXT NOT NULL,confidence DOUBLE PRECISION NOT NULL DEFAULT 0,used_evidence_ids JSONB NOT NULL DEFAULT '[]'::jsonb,used_source_ids JSONB NOT NULL DEFAULT '[]'::jsonb,unsupported_claims JSONB NOT NULL DEFAULT '[]'::jsonb,known_data_gaps JSONB NOT NULL DEFAULT '[]'::jsonb,grounding_valid BOOLEAN NOT NULL DEFAULT FALSE,requires_human_review BOOLEAN NOT NULL DEFAULT FALSE,started_at TIMESTAMPTZ,completed_at TIMESTAMPTZ,created_at TIMESTAMPTZ NOT NULL DEFAULT NOW());
CREATE INDEX IF NOT EXISTS idx_specialist_events_request_id ON audit.specialist_agent_events(request_id);
CREATE INDEX IF NOT EXISTS idx_specialist_events_conversation_id ON audit.specialist_agent_events(conversation_id);
CREATE INDEX IF NOT EXISTS idx_specialist_events_retrieval_event_id ON audit.specialist_agent_events(retrieval_event_id);
CREATE INDEX IF NOT EXISTS idx_specialist_events_grounding_valid ON audit.specialist_agent_events(grounding_valid);
CREATE INDEX IF NOT EXISTS idx_specialist_events_created_at ON audit.specialist_agent_events(created_at);
SELECT table_schema,table_name FROM information_schema.tables WHERE table_schema='audit' AND table_name='specialist_agent_events';