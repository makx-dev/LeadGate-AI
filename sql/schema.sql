-- 1. Main Leads Table
CREATE TABLE IF NOT EXISTS leads (
  id SERIAL PRIMARY KEY,
  email VARCHAR(255) UNIQUE NOT NULL,
  phone VARCHAR(50),
  full_name VARCHAR(255),
  source VARCHAR(100),
  intent VARCHAR(100),
  priority VARCHAR(20) CHECK (priority IN ('High', 'Medium', 'Low')),
  draft_reply TEXT,
  raw_payload JSONB,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Error Logs Table (for the Error Trigger workflow)
CREATE TABLE IF NOT EXISTS error_logs (
  id SERIAL PRIMARY KEY,
  workflow_name VARCHAR(255),
  failed_node VARCHAR(255),
  error_message TEXT,
  raw_payload JSONB,
  created_at TIMESTAMPTZ DEFAULT NOW()
);
