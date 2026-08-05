CREATE TABLE IF NOT EXISTS boardroom.customers (
    customer_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    customer_name TEXT NOT NULL,
    industry TEXT,
    region TEXT,
    customer_segment TEXT,
    account_status TEXT NOT NULL DEFAULT 'active',
    joined_at DATE,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS boardroom.products (
    product_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    product_name TEXT NOT NULL,
    category TEXT,
    unit_price NUMERIC(14,2),
    unit_cost NUMERIC(14,2),
    current_stock INTEGER NOT NULL DEFAULT 0,
    reorder_level INTEGER NOT NULL DEFAULT 0,
    status TEXT NOT NULL DEFAULT 'active',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_product_price
        CHECK (
            unit_price IS NULL
            OR unit_price >= 0
        ),

    CONSTRAINT valid_product_cost
        CHECK (
            unit_cost IS NULL
            OR unit_cost >= 0
        ),

    CONSTRAINT valid_stock
        CHECK (current_stock >= 0),

    CONSTRAINT valid_reorder_level
        CHECK (reorder_level >= 0)
);

CREATE TABLE IF NOT EXISTS boardroom.sales (
    sale_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    customer_id UUID
        REFERENCES boardroom.customers(customer_id),

    product_id UUID
        REFERENCES boardroom.products(product_id),

    sale_date DATE NOT NULL,
    quantity INTEGER NOT NULL,
    unit_price NUMERIC(14,2) NOT NULL,
    discount_amount NUMERIC(14,2) NOT NULL DEFAULT 0,
    total_amount NUMERIC(14,2) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'NGN',
    sales_region TEXT,
    salesperson TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_sale_quantity
        CHECK (quantity > 0),

    CONSTRAINT valid_sale_price
        CHECK (unit_price >= 0),

    CONSTRAINT valid_discount
        CHECK (discount_amount >= 0),

    CONSTRAINT valid_total
        CHECK (total_amount >= 0)
);

CREATE TABLE IF NOT EXISTS boardroom.expenses (
    expense_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    expense_date DATE NOT NULL,
    category TEXT NOT NULL,
    department TEXT,
    amount NUMERIC(14,2) NOT NULL,
    currency CHAR(3) NOT NULL DEFAULT 'NGN',
    description TEXT,
    approved_by TEXT,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT valid_expense_amount
        CHECK (amount >= 0)
);

CREATE TABLE IF NOT EXISTS boardroom.support_tickets (
    ticket_id UUID PRIMARY KEY DEFAULT gen_random_uuid(),

    customer_id UUID
        REFERENCES boardroom.customers(customer_id),

    subject TEXT NOT NULL,
    category TEXT,
    priority TEXT NOT NULL DEFAULT 'medium',
    status TEXT NOT NULL DEFAULT 'open',
    opened_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    resolved_at TIMESTAMPTZ,
    assigned_to TEXT,

    CONSTRAINT valid_ticket_priority
        CHECK (
            priority IN (
                'low',
                'medium',
                'high',
                'critical'
            )
        ),

    CONSTRAINT valid_ticket_status
        CHECK (
            status IN (
                'open',
                'in_progress',
                'resolved',
                'closed'
            )
        )
);

