-- Boardroom AI v2 — Structured data foundation, demo seed and audit
-- Safe to rerun: core seed rows use ON CONFLICT / guarded inserts.

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE SCHEMA IF NOT EXISTS business;
CREATE SCHEMA IF NOT EXISTS audit;

CREATE TABLE IF NOT EXISTS business.customers (
    customer_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_name TEXT NOT NULL,
    email TEXT UNIQUE,
    region TEXT NOT NULL,
    customer_segment TEXT NOT NULL DEFAULT 'standard',
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS business.products (
    product_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_name TEXT NOT NULL UNIQUE,
    category TEXT NOT NULL,
    unit_price NUMERIC(18,2) NOT NULL CHECK (unit_price >= 0),
    stock_quantity INTEGER NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    reorder_level INTEGER NOT NULL DEFAULT 10 CHECK (reorder_level >= 0),
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS business.sales (
    sale_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID NOT NULL REFERENCES business.customers(customer_id),
    product_id UUID NOT NULL REFERENCES business.products(product_id),
    sale_date DATE NOT NULL,
    quantity INTEGER NOT NULL CHECK (quantity > 0),
    unit_price NUMERIC(18,2) NOT NULL CHECK (unit_price >= 0),
    total_amount NUMERIC(18,2) NOT NULL CHECK (total_amount >= 0),
    region TEXT NOT NULL,
    sales_channel TEXT NOT NULL DEFAULT 'direct',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS business.expenses (
    expense_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    expense_date DATE NOT NULL,
    department TEXT NOT NULL,
    expense_category TEXT NOT NULL,
    description TEXT,
    amount NUMERIC(18,2) NOT NULL CHECK (amount >= 0),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS business.support_tickets (
    ticket_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_id UUID REFERENCES business.customers(customer_id),
    subject TEXT NOT NULL,
    description TEXT,
    priority TEXT NOT NULL DEFAULT 'medium'
        CHECK (priority IN ('low','medium','high','critical')),
    status TEXT NOT NULL DEFAULT 'open'
        CHECK (status IN ('open','in_progress','pending','resolved','closed')),
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS audit.structured_query_events (
    structured_query_event_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    workflow_execution_id TEXT,
    request_id TEXT,
    conversation_id TEXT,
    query_name TEXT NOT NULL,
    query_parameters JSONB NOT NULL DEFAULT '{}'::jsonb,
    query_status TEXT NOT NULL,
    row_count INTEGER NOT NULL DEFAULT 0,
    source_registry JSONB NOT NULL DEFAULT '[]'::jsonb,
    result_summary JSONB NOT NULL DEFAULT '[]'::jsonb,
    started_at TIMESTAMPTZ,
    completed_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_sales_sale_date ON business.sales(sale_date);
CREATE INDEX IF NOT EXISTS idx_sales_region ON business.sales(region);
CREATE INDEX IF NOT EXISTS idx_sales_customer ON business.sales(customer_id);
CREATE INDEX IF NOT EXISTS idx_sales_product ON business.sales(product_id);
CREATE INDEX IF NOT EXISTS idx_expenses_date ON business.expenses(expense_date);
CREATE INDEX IF NOT EXISTS idx_expenses_department ON business.expenses(department);
CREATE INDEX IF NOT EXISTS idx_tickets_status_priority
ON business.support_tickets(status, priority);
CREATE INDEX IF NOT EXISTS idx_structured_query_events_created
ON audit.structured_query_events(created_at);

-- Demo customers
INSERT INTO business.customers (customer_name, email, region, customer_segment)
VALUES
('Amina Bello','amina.bello@example.com','Lagos','enterprise'),
('Chinedu Okafor','chinedu.okafor@example.com','Abuja','standard'),
('Bisi Adeyemi','bisi.adeyemi@example.com','Lagos','premium'),
('Daniel Eze','daniel.eze@example.com','Port Harcourt','standard'),
('Fatima Musa','fatima.musa@example.com','Abuja','premium'),
('Grace Nwosu','grace.nwosu@example.com','Port Harcourt','enterprise'),
('Ibrahim Lawal','ibrahim.lawal@example.com','Lagos','standard'),
('Kemi Balogun','kemi.balogun@example.com','Abuja','standard'),
('Musa Abdullahi','musa.abdullahi@example.com','Kano','premium'),
('Ngozi Umeh','ngozi.umeh@example.com','Lagos','enterprise')
ON CONFLICT (email) DO NOTHING;

-- Demo products
INSERT INTO business.products (
    product_name, category, unit_price, stock_quantity, reorder_level
)
VALUES
('Executive Analytics Subscription','Software',150000,50,10),
('Operations Dashboard Licence','Software',95000,8,12),
('Board Reporting Package','Consulting',250000,25,5),
('Revenue Optimisation Workshop','Training',180000,6,8),
('Data Quality Audit','Consulting',300000,15,5),
('Team Intelligence Training','Training',120000,4,10),
('Monthly Insight Retainer','Services',200000,30,6),
('Customer Support Add-on','Services',75000,7,10)
ON CONFLICT (product_name) DO UPDATE SET
    category = EXCLUDED.category,
    unit_price = EXCLUDED.unit_price,
    stock_quantity = EXCLUDED.stock_quantity,
    reorder_level = EXCLUDED.reorder_level,
    updated_at = NOW();

-- Demo sales generated deterministically from customer/product row order.
WITH c AS (
    SELECT customer_id, region, ROW_NUMBER() OVER (ORDER BY customer_name) AS rn
    FROM business.customers
),
p AS (
    SELECT product_id, unit_price, ROW_NUMBER() OVER (ORDER BY product_name) AS rn
    FROM business.products
),
seed AS (
    SELECT
        gs,
        ((gs - 1) % 10) + 1 AS customer_rn,
        ((gs * 3 - 1) % 8) + 1 AS product_rn,
        (CURRENT_DATE - ((gs * 2) % 90))::date AS sale_date,
        ((gs - 1) % 4) + 1 AS quantity
    FROM generate_series(1,120) gs
)
INSERT INTO business.sales (
    customer_id, product_id, sale_date, quantity,
    unit_price, total_amount, region, sales_channel
)
SELECT
    c.customer_id,
    p.product_id,
    s.sale_date,
    s.quantity,
    p.unit_price,
    p.unit_price * s.quantity,
    c.region,
    CASE WHEN s.gs % 3 = 0 THEN 'online'
         WHEN s.gs % 3 = 1 THEN 'direct'
         ELSE 'partner' END
FROM seed s
JOIN c ON c.rn = s.customer_rn
JOIN p ON p.rn = s.product_rn
WHERE NOT EXISTS (SELECT 1 FROM business.sales);

-- Demo expenses
INSERT INTO business.expenses (
    expense_date, department, expense_category, description, amount
)
SELECT
    CURRENT_DATE - (gs * 3),
    (ARRAY['Finance','Operations','Sales','Technology','Customer Success'])[((gs - 1) % 5) + 1],
    (ARRAY['Software','Travel','Utilities','Marketing','Professional Services'])[((gs - 1) % 5) + 1],
    'Demo expense ' || gs,
    (50000 + (gs * 12500))::numeric(18,2)
FROM generate_series(1,25) gs
WHERE NOT EXISTS (SELECT 1 FROM business.expenses);

-- Demo tickets
WITH c AS (
    SELECT customer_id, ROW_NUMBER() OVER (ORDER BY customer_name) AS rn
    FROM business.customers
),
seed AS (
    SELECT gs, ((gs - 1) % 10) + 1 AS customer_rn
    FROM generate_series(1,15) gs
)
INSERT INTO business.support_tickets (
    customer_id, subject, description, priority, status,
    created_at, updated_at
)
SELECT
    c.customer_id,
    'Demo support request ' || s.gs,
    'Generated support ticket for Boardroom AI testing.',
    (ARRAY['low','medium','high','critical'])[((s.gs - 1) % 4) + 1],
    (ARRAY['open','in_progress','pending','resolved','closed'])[((s.gs - 1) % 5) + 1],
    NOW() - (s.gs || ' days')::interval,
    NOW() - ((s.gs - 1) || ' days')::interval
FROM seed s
JOIN c ON c.rn = s.customer_rn
WHERE NOT EXISTS (SELECT 1 FROM business.support_tickets);

-- Verification
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM business.customers
UNION ALL
SELECT 'products', COUNT(*) FROM business.products
UNION ALL
SELECT 'sales', COUNT(*) FROM business.sales
UNION ALL
SELECT 'expenses', COUNT(*) FROM business.expenses
UNION ALL
SELECT 'support_tickets', COUNT(*) FROM business.support_tickets
UNION ALL
SELECT 'structured_query_events', COUNT(*) FROM audit.structured_query_events;
