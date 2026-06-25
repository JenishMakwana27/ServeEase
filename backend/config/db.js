const { Pool } = require('pg');
const { v4: uuidv4 } = require('uuid');
require('dotenv').config();

let pool = null;
let useMockDb = false;

// In-Memory Database Store for simulator fallback
const mockDb = {
  users: [],
  categories: [
    { id: 1, name: 'Cleaning', icon: 'cleaning_services', description: 'Professional home sanitization' },
    { id: 2, name: 'Plumbing', icon: 'plumbing', description: 'Tap installations and leakage repairs' },
    { id: 3, name: 'Electrical', icon: 'bolt', description: 'Switch installation and appliance repair' }
  ],
  services: [
    { id: 1, category_id: 1, name: 'Deep Cleaning', description: 'Complete house cleaning and disinfection.', base_price: 150.00, duration: '4 hrs', image_url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c' },
    { id: 2, category_id: 1, name: 'Kitchen Cleaning', description: 'Deep degreasing of countertops and stove.', base_price: 80.00, duration: '2 hrs', image_url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c' },
    { id: 3, category_id: 1, name: 'Bathroom Sanitization', description: 'Deep descaling and disinfection.', base_price: 50.00, duration: '1.5 hrs', image_url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuBQ6DFl7Vq5cedVEe1Eof67gqD4JoUb-ORaIraaHWGMB52BcGQSnZEiQ-IrNXxdJZo_ipLlLgeC0GXz6VDRGHSE6YbeNg2oL3P1hDmNKQVfrJv1Q3lmlNiIcQtpeq2twPu5zC6PfF_oA5FaiYzEzv2AoFq969L7ZX0zFDZzAatJDdwlFm4VqIBZ62QalMnQKy67HWbeIbsraXY8ZSjnOTXoks-WJ9JclZt_fcq45b2MStuxSatxeWzy-eqAfBmQaeb226WbAa4gg_3c' },
    { id: 4, category_id: 2, name: 'Tap Repair & Installation', description: 'Fixing leaky taps or installation of a new sink/shower faucet.', base_price: 25.00, duration: '1 hr', image_url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7' },
    { id: 5, category_id: 2, name: 'Drain Unblocking', description: 'Clearing blockages in kitchen sinks or toilets.', base_price: 35.00, duration: '1 hr', image_url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7' },
    { id: 6, category_id: 3, name: 'Switch & Socket Installation', description: 'Replacing damaged switchboards or fixing short circuits.', base_price: 30.00, duration: '1 hr', image_url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7' },
    { id: 7, category_id: 3, name: 'Fan Repair & Installation', description: 'Assembling and mounting standard ceiling or exhaust fans.', base_price: 45.00, duration: '1.5 hrs', image_url: 'https://lh3.googleusercontent.com/aida-public/AB6AXuCdUPI_W541X9OHoB1tZnAeQkJ5X2W3DZApZ-j_OBmT_W8r2woI_XHYYBO_bmPQZ1Tuki2V5AkU9T0KCkQIjAuOxKLMQDoQGiXyFyAQt9fmx-78yrBLfTegzxlZcV7aoxB4kjxQ0dkyQeqBBz9VgKxV9MC5_WsmbmBdIjroCCZr6by6dSU9-OeMnU0Cj53gAd18S6pOtJkouBFpF-1UPNEOCUhQfctq6qMWfelGatz6c9Z7rBewGMgfP7yBon4qjziFNiQB_mymkUF7' }
  ],
  providers: [],
  bookings: [],
  booking_status_history: [],
  reviews: [],
  notifications: []
};

// Seed a couple of mock providers for testing
const mockProviderUser1 = {
  id: 'provider-uuid-1111-1111',
  firebase_uid: 'provider-uuid-1111-1111',
  phone: '+919999999991',
  name: 'John Doe (Elite Cleaning)',
  email: 'john.cleaning@doorstep.com',
  role: 'provider',
  fcm_token: 'mock-provider-fcm-1',
  created_at: new Date()
};
const mockProviderUser2 = {
  id: 'provider-uuid-2222-2222',
  firebase_uid: 'provider-uuid-2222-2222',
  phone: '+919999999992',
  name: 'Sam Smith (Zap Electricians)',
  email: 'sam.electric@doorstep.com',
  role: 'provider',
  fcm_token: 'mock-provider-fcm-2',
  created_at: new Date()
};
mockDb.users.push(mockProviderUser1);
mockDb.users.push(mockProviderUser2);

mockDb.providers.push({
  id: mockProviderUser1.id,
  is_available: true,
  service_type: 'Cleaning',
  rating: 4.90,
  current_lat: '12.971598',
  current_lng: '77.594562',
  updated_at: new Date()
});
mockDb.providers.push({
  id: mockProviderUser2.id,
  is_available: true,
  service_type: 'Electrical',
  rating: 4.80,
  current_lat: '12.961598',
  current_lng: '77.584562',
  updated_at: new Date()
});

if (process.env.DATABASE_URL) {
  pool = new Pool({
    connectionString: process.env.DATABASE_URL,
    ssl: process.env.DATABASE_URL.includes('neon.tech') ? { rejectUnauthorized: false } : false,
    connectionTimeoutMillis: 5000
  });

  // Verify connection
  pool.query('SELECT NOW()')
    .then(() => {
      console.log('Successfully connected to PostgreSQL database.');
    })
    .catch(err => {
      console.warn('PostgreSQL connection failed. Falling back to In-Memory Simulator. Error:', err.message);
      useMockDb = true;
    });
} else {
  console.warn('DATABASE_URL is not set. Falling back to In-Memory Simulator.');
  useMockDb = true;
}

// Custom simple SQL mock runner
async function mockQuery(text, params = []) {
  const normalizedText = text.replace(/\s+/g, ' ').trim();

  // 1. Categories
  if (normalizedText.startsWith('SELECT * FROM categories')) {
    return { rows: mockDb.categories };
  }

  // 2. Services under category
  if (normalizedText.includes('SELECT * FROM services WHERE category_id =')) {
    const categoryId = params[0];
    const rows = mockDb.services.filter(s => s.category_id === Number(categoryId));
    return { rows };
  }

  // 3. Service by id
  if (normalizedText.includes('SELECT * FROM services WHERE id =')) {
    const serviceId = params[0];
    const service = mockDb.services.find(s => s.id === Number(serviceId));
    return { rows: service ? [service] : [] };
  }

  // 3b. Category name by id
  if (normalizedText.includes('SELECT name FROM categories WHERE id =')) {
    const categoryId = params[0];
    const category = mockDb.categories.find(c => c.id === Number(categoryId));
    return { rows: category ? [{ name: category.name }] : [] };
  }

  // 4. User find by firebase_uid or phone or id
  if (normalizedText.includes('SELECT * FROM users WHERE firebase_uid =')) {
    const uid = params[0];
    const user = mockDb.users.find(u => u.firebase_uid === uid);
    return { rows: user ? [user] : [] };
  }
  if (normalizedText.includes('SELECT * FROM users WHERE phone =')) {
    const phone = params[0];
    const user = mockDb.users.find(u => u.phone === phone);
    return { rows: user ? [user] : [] };
  }
  if (normalizedText.includes('SELECT * FROM users WHERE id =')) {
    const id = params[0];
    const user = mockDb.users.find(u => u.id === id);
    return { rows: user ? [user] : [] };
  }

  // 5. Insert user
  if (normalizedText.startsWith('INSERT INTO users')) {
    // INSERT INTO users (phone, firebase_uid, name, email, role) VALUES ($1, $2, $3, $4, $5) RETURNING *
    const [phone, firebase_uid, name, email, role] = params;
    const newUser = {
      id: uuidv4(),
      firebase_uid: firebase_uid || null,
      phone,
      name: name || null,
      email: email || null,
      role: role || 'none',
      fcm_token: null,
      created_at: new Date()
    };
    mockDb.users.push(newUser);
    return { rows: [newUser] };
  }

  // 6. Update user role
  if (normalizedText.startsWith('UPDATE users SET role =')) {
    // UPDATE users SET role = $1 WHERE id = $2 RETURNING *
    const [role, id] = params;
    const user = mockDb.users.find(u => u.id === id);
    if (user) {
      user.role = role;
    }
    return { rows: user ? [user] : [] };
  }

  // 7. Update user profile (name, email)
  if (normalizedText.startsWith('UPDATE users SET name = COALESCE') || normalizedText.startsWith('UPDATE users SET email = COALESCE')) {
    // UPDATE users SET name = COALESCE($1, name), email = COALESCE($2, email) WHERE id = $3 RETURNING id, phone, name, email, role, created_at
    const [name, email, id] = params;
    const user = mockDb.users.find(u => u.id === id);
    if (user) {
      user.name = name || user.name;
      user.email = email || user.email;
    }
    return { rows: user ? [user] : [] };
  }

  // 8. Update FCM token
  if (normalizedText.startsWith('UPDATE users SET fcm_token =')) {
    // UPDATE users SET fcm_token = $1 WHERE id = $2 RETURNING *
    const [fcm_token, id] = params;
    const user = mockDb.users.find(u => u.id === id);
    if (user) {
      user.fcm_token = fcm_token;
    }
    return { rows: user ? [user] : [] };
  }

  // 8. Insert Provider
  if (normalizedText.startsWith('INSERT INTO providers')) {
    // INSERT INTO providers (id, service_type, is_available) VALUES ($1, $2, $3) RETURNING *
    const [id, service_type, is_available] = params;
    const newProvider = {
      id,
      service_type,
      is_available: is_available !== undefined ? is_available : true,
      rating: 5.0,
      current_lat: '12.971598',
      current_lng: '77.594562',
      updated_at: new Date()
    };
    mockDb.providers.push(newProvider);
    return { rows: [newProvider] };
  }

  // 9. Select provider detail or list by service_type
  if (normalizedText.includes('SELECT * FROM providers WHERE id =')) {
    const id = params[0];
    const provider = mockDb.providers.find(p => p.id === id);
    return { rows: provider ? [provider] : [] };
  }
  if (normalizedText.includes('SELECT * FROM providers WHERE service_type =') && normalizedText.includes('is_available = true')) {
    const serviceType = params[0];
    const rows = mockDb.providers.filter(p => p.service_type.toLowerCase() === serviceType.toLowerCase() && p.is_available === true);
    return { rows };
  }

  // 9b. Provider service_type lookup for booking assignment
  if (normalizedText.includes('SELECT p.id FROM providers p JOIN users u ON p.id = u.id WHERE p.service_type =') && normalizedText.includes('is_available = true')) {
    const serviceType = params[0];
    const availableProviders = mockDb.providers.filter(p => p.service_type.toLowerCase() === serviceType.toLowerCase() && p.is_available === true);
    return { rows: availableProviders.map(p => ({ id: p.id })) };
  }

  // 9c. Provider service_type by id
  if (normalizedText.includes('SELECT service_type FROM providers WHERE id =')) {
    const id = params[0];
    const provider = mockDb.providers.find(p => p.id === id);
    return { rows: provider ? [{ service_type: provider.service_type }] : [] };
  }

  // 10. Insert Booking
  if (normalizedText.startsWith('INSERT INTO bookings')) {
    // INSERT INTO bookings (customer_id, service_id, scheduled_time, address, total_amount, status) VALUES ($1, $2, $3, $4, $5, $6) RETURNING *
    const [customer_id, service_id, scheduled_time, address, total_amount, status] = params;
    const newBooking = {
      id: uuidv4(),
      customer_id,
      provider_id: null,
      service_id: Number(service_id),
      scheduled_time: new Date(scheduled_time),
      address,
      total_amount: Number(total_amount),
      status: status || 'pending',
      created_at: new Date()
    };
    mockDb.bookings.push(newBooking);

    // Add to history
    mockDb.booking_status_history.push({
      id: uuidv4(),
      booking_id: newBooking.id,
      status: newBooking.status,
      changed_at: new Date(),
      notes: 'Booking created'
    });

    return { rows: [newBooking] };
  }

  // 11. Select bookings for customer or provider
  if (normalizedText.includes('SELECT * FROM bookings WHERE customer_id =')) {
    const customerId = params[0];
    const rows = mockDb.bookings.filter(b => b.customer_id === customerId);
    // Enrich with service and provider name if possible
    const enriched = rows.map(b => {
      const s = mockDb.services.find(ser => ser.id === b.service_id);
      const p = b.provider_id ? mockDb.users.find(u => u.id === b.provider_id) : null;
      return {
        ...b,
        service_name: s ? s.name : 'Unknown Service',
        service_image: s ? s.image_url : '',
        provider_name: p ? p.name : null,
        provider_phone: p ? p.phone : null
      };
    });
    // Sort by created_at desc
    enriched.sort((a, b) => b.created_at - a.created_at);
    return { rows: enriched };
  }
  if (normalizedText.includes('SELECT * FROM bookings WHERE provider_id =')) {
    const providerId = params[0];
    const rows = mockDb.bookings.filter(b => b.provider_id === providerId);
    const enriched = rows.map(b => {
      const s = mockDb.services.find(ser => ser.id === b.service_id);
      const c = mockDb.users.find(u => u.id === b.customer_id);
      return {
        ...b,
        service_name: s ? s.name : 'Unknown Service',
        service_image: s ? s.image_url : '',
        customer_name: c ? c.name : 'Unknown Customer',
        customer_phone: c ? c.phone : ''
      };
    });
    enriched.sort((a, b) => b.created_at - a.created_at);
    return { rows: enriched };
  }

  // 12. Find bookings by id (full detail)
  if (normalizedText.includes('SELECT * FROM bookings WHERE id =')) {
    const bookingId = params[0];
    const b = mockDb.bookings.find(bo => bo.id === bookingId);
    if (b) {
      const s = mockDb.services.find(ser => ser.id === b.service_id);
      const c = mockDb.users.find(u => u.id === b.customer_id);
      const p = b.provider_id ? mockDb.users.find(u => u.id === b.provider_id) : null;
      const pDetails = b.provider_id ? mockDb.providers.find(pd => pd.id === b.provider_id) : null;
      return {
        rows: [{
          ...b,
          service_name: s ? s.name : 'Unknown Service',
          service_image: s ? s.image_url : '',
          customer_name: c ? c.name : 'Unknown Customer',
          customer_phone: c ? c.phone : '',
          provider_name: p ? p.name : null,
          provider_phone: p ? p.phone : null,
          provider_lat: pDetails ? pDetails.current_lat : null,
          provider_lng: pDetails ? pDetails.current_lng : null
        }]
      };
    }
    return { rows: [] };
  }

  // 12b. Find booking by id (status and customer_id only)
  if (normalizedText.includes('SELECT status, customer_id FROM bookings WHERE id =')) {
    const bookingId = params[0];
    const b = mockDb.bookings.find(bo => bo.id === bookingId);
    return { rows: b ? [{ status: b.status, customer_id: b.customer_id }] : [] };
  }

  // 12c. Find booking by id (customer_id, provider_id)
  if (normalizedText.includes('SELECT customer_id, provider_id FROM bookings WHERE id =')) {
    const bookingId = params[0];
    const b = mockDb.bookings.find(bo => bo.id === bookingId);
    return { rows: b ? [{ customer_id: b.customer_id, provider_id: b.provider_id }] : [] };
  }

  // 13. Update booking status - specific: assign provider
  if (normalizedText.includes("status = 'assigned'") && normalizedText.includes('provider_id = $1') && params.length === 2) {
    const [provider_id, id] = params;
    const b = mockDb.bookings.find(bo => bo.id === id);
    if (b) {
      b.status = 'assigned';
      b.provider_id = provider_id;
      mockDb.booking_status_history.push({
        id: uuidv4(),
        booking_id: b.id,
        status: 'assigned',
        changed_at: new Date(),
        notes: `Assigned to provider ${provider_id}`
      });
    }
    return { rows: b ? [b] : [] };
  }

  // 13b. Update booking status - generic: status = $1 WHERE id = $2
  if (normalizedText.startsWith('UPDATE bookings SET status =') && params.length === 2) {
    const [status, id] = params;
    const b = mockDb.bookings.find(bo => bo.id === id);
    if (b) {
      b.status = status;
      mockDb.booking_status_history.push({
        id: uuidv4(),
        booking_id: b.id,
        status,
        changed_at: new Date(),
        notes: `Status updated to ${status}`
      });
    }
    return { rows: b ? [b] : [] };
  }

  // 14. Pending booking requests for provider type
  // SELECT b.*, s.name as service_name FROM bookings b JOIN services s ON b.service_id = s.id WHERE b.status = 'pending' AND s.category_id = (SELECT id FROM categories WHERE name = $1)
  if (normalizedText.includes("WHERE b.status = 'pending'") || normalizedText.includes("b.status = 'pending'")) {
    const serviceType = params[0]; // e.g. Cleaning
    const matchingCat = mockDb.categories.find(c => c.name.toLowerCase() === serviceType.toLowerCase());
    if (matchingCat) {
      const pendingBookings = mockDb.bookings.filter(b => b.status === 'pending');
      const rows = [];
      for (const b of pendingBookings) {
        const s = mockDb.services.find(ser => ser.id === b.service_id);
        if (s && s.category_id === matchingCat.id) {
          const c = mockDb.users.find(u => u.id === b.customer_id);
          rows.push({
            ...b,
            service_name: s.name,
            service_image: s.image_url,
            customer_name: c ? c.name : 'Customer',
            customer_phone: c ? c.phone : ''
          });
        }
      }
      return { rows };
    }
    return { rows: [] };
  }

  // 15. Update provider availability
  if (normalizedText.startsWith('UPDATE providers SET is_available =')) {
    // UPDATE providers SET is_available = $1 WHERE id = $2
    const [isAvailable, id] = params;
    const provider = mockDb.providers.find(p => p.id === id);
    if (provider) {
      provider.is_available = isAvailable;
    }
    return { rows: provider ? [provider] : [] };
  }

  // 15b. Update provider coordinates
  if (normalizedText.startsWith('UPDATE providers SET current_lat =')) {
    // UPDATE providers SET current_lat = $1, current_lng = $2, updated_at = NOW() WHERE id = $3 RETURNING *
    const [lat, lng, id] = params;
    const provider = mockDb.providers.find(p => p.id === id);
    if (provider) {
      provider.current_lat = lat;
      provider.current_lng = lng;
      provider.updated_at = new Date();
    }
    return { rows: provider ? [provider] : [] };
  }

  // 16. Notifications
  if (normalizedText.startsWith('INSERT INTO notifications')) {
    // INSERT INTO notifications (user_id, title, body, is_read) VALUES ($1, $2, $3, $4)
    const [user_id, title, body, is_read] = params;
    const notification = {
      id: uuidv4(),
      user_id,
      title,
      body,
      is_read: is_read || false,
      created_at: new Date()
    };
    mockDb.notifications.push(notification);
    return { rows: [notification] };
  }

  if (normalizedText.startsWith('SELECT fcm_token FROM users WHERE id =')) {
    const id = params[0];
    const user = mockDb.users.find(u => u.id === id);
    return { rows: user && user.fcm_token ? [{ fcm_token: user.fcm_token }] : [] };
  }

  if (normalizedText.startsWith('SELECT * FROM notifications WHERE user_id =')) {
    const userId = params[0];
    const rows = mockDb.notifications.filter(n => n.user_id === userId).sort((a, b) => b.created_at - a.created_at);
    return { rows };
  }

  if (normalizedText.startsWith('UPDATE notifications SET is_read = true WHERE user_id =')) {
    const userId = params[0];
    mockDb.notifications.forEach(n => { if (n.user_id === userId) n.is_read = true; });
    return { rows: [] };
  }

  // 17. Reviews
  if (normalizedText.startsWith('INSERT INTO reviews')) {
    // INSERT INTO reviews (booking_id, customer_id, provider_id, rating, comment) VALUES ($1, $2, $3, $4, $5) RETURNING *
    const [booking_id, customer_id, provider_id, rating, comment] = params;
    const newReview = {
      id: uuidv4(),
      booking_id,
      customer_id,
      provider_id,
      rating: Number(rating),
      comment,
      created_at: new Date()
    };
    mockDb.reviews.push(newReview);
    return { rows: [newReview] };
  }

  // Default fallback
  console.log(`[MOCK DB] Unhandled query: "${normalizedText}"`);
  return { rows: [] };
}

module.exports = {
  query: (text, params) => {
    if (useMockDb) {
      return mockQuery(text, params);
    }
    return pool.query(text, params);
  },
  getMockDbState: () => mockDb // For testing/debugging state
};
