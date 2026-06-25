-- Schema creation script for DoorStep (Urban Company Clone)

-- Enable UUID extension (usually enabled in Postgres by default)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Users Table
CREATE TABLE IF NOT EXISTS users (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    firebase_uid VARCHAR(255) UNIQUE,
    phone VARCHAR(50) UNIQUE NOT NULL,
    name VARCHAR(255),
    email VARCHAR(255),
    role VARCHAR(50) DEFAULT 'none', -- 'customer', 'provider', 'none'
    fcm_token TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Categories Table
CREATE TABLE IF NOT EXISTS categories (
    id SERIAL PRIMARY KEY,
    name VARCHAR(255) UNIQUE NOT NULL,
    icon VARCHAR(255) NOT NULL, -- Material Symbols Outlined icon name (e.g. 'cleaning_services')
    description TEXT
);

-- 3. Services Table
CREATE TABLE IF NOT EXISTS services (
    id SERIAL PRIMARY KEY,
    category_id INT REFERENCES categories(id) ON DELETE CASCADE,
    name VARCHAR(255) NOT NULL,
    description TEXT,
    base_price NUMERIC(10, 2) NOT NULL,
    duration VARCHAR(100) NOT NULL, -- e.g. '2 hrs'
    image_url TEXT
);

-- 4. Providers Table (details of user when role is provider)
CREATE TABLE IF NOT EXISTS providers (
    id UUID PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
    is_available BOOLEAN DEFAULT TRUE,
    service_type VARCHAR(100), -- category name matches this e.g. 'Cleaning', 'Plumbing', 'Electrical'
    rating NUMERIC(3, 2) DEFAULT 5.00,
    current_lat VARCHAR(50),
    current_lng VARCHAR(50),
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 5. Bookings Table
CREATE TABLE IF NOT EXISTS bookings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    customer_id UUID REFERENCES users(id) ON DELETE CASCADE,
    provider_id UUID REFERENCES users(id) ON DELETE SET NULL, -- assigned provider
    service_id INT REFERENCES services(id) ON DELETE RESTRICT,
    scheduled_time TIMESTAMP NOT NULL,
    address TEXT NOT NULL,
    total_amount NUMERIC(10, 2) NOT NULL,
    status VARCHAR(50) DEFAULT 'pending', -- 'pending', 'assigned', 'on_the_way', 'started', 'completed', 'cancelled'
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 6. Booking Status History (tracking state changes)
CREATE TABLE IF NOT EXISTS booking_status_history (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    booking_id UUID REFERENCES bookings(id) ON DELETE CASCADE,
    status VARCHAR(50) NOT NULL,
    changed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    notes TEXT
);

-- 7. Reviews Table
CREATE TABLE IF NOT EXISTS reviews (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    booking_id UUID UNIQUE REFERENCES bookings(id) ON DELETE CASCADE,
    customer_id UUID REFERENCES users(id) ON DELETE CASCADE,
    provider_id UUID REFERENCES users(id) ON DELETE CASCADE,
    rating INT CHECK (rating >= 1 AND rating <= 5),
    comment TEXT,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 8. Notifications Table
CREATE TABLE IF NOT EXISTS notifications (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    title VARCHAR(255) NOT NULL,
    body TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Seed Initial Categories
INSERT INTO categories (name, icon, description) VALUES
('Cleaning', 'cleaning_services', 'Professional home sanitization and deep cleaning services'),
('Plumbing', 'plumbing', 'Tap installations, leakage repairs, and sewer unblocking'),
('Electrical', 'bolt', 'Switch installation, wiring repairs, and home appliance set up')
ON CONFLICT (name) DO UPDATE SET icon = EXCLUDED.icon, description = EXCLUDED.description;

-- Seed Initial Services
-- Cleaning
INSERT INTO services (category_id, name, description, base_price, duration, image_url) VALUES
((SELECT id FROM categories WHERE name='Cleaning'), 'Deep Cleaning', 'Complete house cleaning and disinfection using eco-friendly materials.', 150.00, '4 hrs', 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c'),
((SELECT id FROM categories WHERE name='Cleaning'), 'Kitchen Cleaning', 'Deep degreasing of countertops, stove, exhaust fan, and external cabinets.', 80.00, '2 hrs', 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c'),
((SELECT id FROM categories WHERE name='Cleaning'), 'Bathroom Sanitization', 'Deep descaling and disinfection of tiles, sink, tub, and toilet bowl.', 50.00, '1.5 hrs', 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c')
ON CONFLICT DO NOTHING;

-- Plumbing
INSERT INTO services (category_id, name, description, base_price, duration, image_url) VALUES
((SELECT id FROM categories WHERE name='Plumbing'), 'Tap Repair & Installation', 'Fixing leaky taps or installation of a new sink/shower faucet.', 25.00, '1 hr', 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7'),
((SELECT id FROM categories WHERE name='Plumbing'), 'Drain Unblocking', 'Clearing blockages in kitchen sinks, bathroom floor drains, or toilets.', 35.00, '1 hr', 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7')
ON CONFLICT DO NOTHING;

-- Electrical
INSERT INTO services (category_id, name, description, base_price, duration, image_url) VALUES
((SELECT id FROM categories WHERE name='Electrical'), 'Switch & Socket Installation', 'Replacing damaged switchboards, installing smart plugs, or fixing short circuits.', 30.00, '1 hr', 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7'),
((SELECT id FROM categories WHERE name='Electrical'), 'Fan Repair & Installation', 'Assembling and mounting standard ceiling or exhaust fans.', 45.00, '1.5 hrs', 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7')
ON CONFLICT DO NOTHING;
