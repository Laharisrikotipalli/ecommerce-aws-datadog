-- Idempotent schema + seed data (safe to run repeatedly)
CREATE TABLE IF NOT EXISTS products (
    id           SERIAL PRIMARY KEY,
    sku          VARCHAR(32)  UNIQUE NOT NULL,
    name         VARCHAR(120) NOT NULL,
    description  TEXT         NOT NULL DEFAULT '',
    category     VARCHAR(48)  NOT NULL,
    price_cents  INTEGER      NOT NULL CHECK (price_cents >= 0),
    stock        INTEGER      NOT NULL DEFAULT 0,
    created_at   TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_products_category ON products (category);

CREATE TABLE IF NOT EXISTS orders (
    id           SERIAL PRIMARY KEY,
    product_id   INTEGER     NOT NULL REFERENCES products (id),
    quantity     INTEGER     NOT NULL CHECK (quantity > 0),
    total_cents  INTEGER     NOT NULL,
    status       VARCHAR(16) NOT NULL DEFAULT 'created',
    created_at   TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO products (sku, name, description, category, price_cents, stock) VALUES
 ('ELEC-001', 'Wireless Earbuds',        'Bluetooth 5.3 earbuds, 24h battery',   'electronics',  4999, 200),
 ('ELEC-002', 'Smart Watch',             'Fitness tracking, AMOLED display',     'electronics', 12999, 120),
 ('ELEC-003', 'Portable Charger 20000',  '20000 mAh USB-C power bank',           'electronics',  3499, 300),
 ('ELEC-004', '4K Action Camera',        'Waterproof 4K camera',                 'electronics',  8999,  80),
 ('ELEC-005', 'Mechanical Keyboard',     'Hot-swappable RGB keyboard',           'electronics',  7499, 150),
 ('HOME-001', 'Ceramic Mug Set',         'Set of 4 stoneware mugs',              'home',         2499, 400),
 ('HOME-002', 'LED Desk Lamp',           'Dimmable lamp with USB port',          'home',         2999, 250),
 ('HOME-003', 'Cotton Bed Sheets',       'Queen size, 400 thread count',         'home',         5999, 180),
 ('HOME-004', 'Cast Iron Skillet',       '12 inch pre-seasoned skillet',         'home',         3999, 140),
 ('HOME-005', 'Aroma Diffuser',          'Ultrasonic essential oil diffuser',    'home',         2199, 220),
 ('FASH-001', 'Running Shoes',           'Lightweight breathable trainers',      'fashion',      6999, 160),
 ('FASH-002', 'Denim Jacket',            'Classic fit denim jacket',             'fashion',      5499, 110),
 ('FASH-003', 'Canvas Backpack',         '25L water-resistant backpack',         'fashion',      3999, 210),
 ('FASH-004', 'Wool Scarf',              'Soft merino wool scarf',               'fashion',      1999, 260),
 ('FASH-005', 'Polarized Sunglasses',    'UV400 polarized lenses',               'fashion',      2999, 190),
 ('BOOK-001', 'Cloud Architecture Handbook', 'Patterns for resilient systems',   'books',        3499, 500),
 ('BOOK-002', 'Site Reliability Basics', 'Observability and incident response',  'books',        2999, 450),
 ('BOOK-003', 'Terraform in Practice',   'Infrastructure as Code guide',         'books',        3299, 380),
 ('SPRT-001', 'Yoga Mat',                'Non-slip 6mm mat',                     'sports',       1999, 320),
 ('SPRT-002', 'Adjustable Dumbbells',    'Pair, 2-24 kg adjustable',             'sports',      14999,  60)
ON CONFLICT (sku) DO NOTHING;
