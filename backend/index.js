const express = require('express');
const cors = require('cors');
const jwt = require('jsonwebtoken');
const db = require('./config/db');
const { verifyJWT, verifyFirebaseToken } = require('./middleware/auth');
const { sendPushNotification } = require('./utils/fcm');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// Middleware
app.use(cors());
app.use(express.json({
  verify: (req, res, buf) => {
    req.rawBody = buf;
  }
}));

app.use((err, req, res, next) => {
  if (err instanceof SyntaxError && err.status === 400 && 'body' in err) {
    return res.status(400).json({ error: 'Invalid JSON payload' });
  }
  next(err);
});

// Base Route
app.get('/', (req, res) => {
  res.json({ message: 'Welcome to DoorStep API (Urban Company Clone Backend)' });
});

// ----------------------------------------------------
// 1. Authentication Endpoints
// ----------------------------------------------------

// Verify Firebase ID Token, create user if new, issue JWT
app.post('/api/auth/verify-token', verifyFirebaseToken, async (req, res) => {
  try {
    const { uid, phone_number, name, email } = req.firebaseUser;
    
      // Check if user exists by firebase_uid OR phone (handles mock UIDs that change per call)
  let userResult = await db.query(
    'SELECT * FROM users WHERE firebase_uid = $1 OR phone = $2',
    [uid, phone_number]
  );
  let user = userResult.rows[0];

  if (!user) {
    // Create user
    const insertResult = await db.query(
      'INSERT INTO users (phone, firebase_uid, name, email, role) VALUES ($1, $2, $3, $4, $5) RETURNING *',
      [phone_number, uid, name, email, 'none']
    );
    user = insertResult.rows[0];
    console.log(`Created new user with ID: ${user.id}, Phone: ${user.phone}`);
  } else {
    // Sync firebase_uid (handles mock UID changing per call) and fill in name/email if missing
    const updateResult = await db.query(
      `UPDATE users 
      SET firebase_uid = $1, 
          name = COALESCE(name, $2), 
          email = COALESCE(email, $3) 
      WHERE id = $4 
      RETURNING *`,
      [uid, name, email, user.id]
    );
    user = updateResult.rows[0];
    console.log(`Authenticated existing user with ID: ${user.id}, Phone: ${user.phone}`);
  }

    // Issue JWT token for future API calls
    const jwtToken = jwt.sign(
      { id: user.id, phone: user.phone, role: user.role },
      process.env.JWT_SECRET || 'doorstep_secret',
      { expiresIn: '30d' }
    );

    res.json({
      user: {
        id: user.id,
        phone: user.phone,
        name: user.name,
        email: user.email,
        role: user.role
      },
      token: jwtToken,
      requiresRoleSelection: user.role === 'none'
    });
  } catch (err) {
    console.error('Verify token endpoint error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Select user role (Customer or Provider)
app.post('/api/auth/select-role', verifyJWT, async (req, res) => {
  try {
    const userId = req.user.id;
    const { role, serviceType } = req.body; // 'customer' or 'provider'

    if (role !== 'customer' && role !== 'provider') {
      return res.status(400).json({ error: 'Invalid role selection. Must be customer or provider.' });
    }

    // Check if user already has a role
    const userResult = await db.query('SELECT role FROM users WHERE id = $1', [userId]);
    const currentUser = userResult.rows[0];
    
    if (!currentUser) {
      return res.status(404).json({ error: 'User not found' });
    }

    // Update user role
    const updateResult = await db.query(
      'UPDATE users SET role = $1 WHERE id = $2 RETURNING *',
      [role, userId]
    );
    const updatedUser = updateResult.rows[0];

    // If role is provider, register provider specific details
    if (role === 'provider') {
      if (!serviceType) {
        return res.status(400).json({ error: 'Service type is required for providers' });
      }
      
      // Check if provider record already exists
      const provResult = await db.query('SELECT * FROM providers WHERE id = $1', [userId]);
      if (provResult.rows.length === 0) {
        await db.query(
          'INSERT INTO providers (id, service_type, is_available) VALUES ($1, $2, $3)',
          [userId, serviceType, true]
        );
      } else {
        await db.query(
          'UPDATE providers SET service_type = $1, is_available = true WHERE id = $2',
          [serviceType, userId]
        );
      }
    }

    // Re-issue JWT token with the new role
    const jwtToken = jwt.sign(
      { id: updatedUser.id, phone: updatedUser.phone, role: updatedUser.role },
      process.env.JWT_SECRET || 'doorstep_secret',
      { expiresIn: '30d' }
    );

    res.json({
      user: {
        id: updatedUser.id,
        phone: updatedUser.phone,
        name: updatedUser.name,
        email: updatedUser.email,
        role: updatedUser.role
      },
      token: jwtToken
    });
  } catch (err) {
    console.error('Select role endpoint error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Update FCM Device Token
app.post('/api/auth/fcm-token', verifyJWT, async (req, res) => {
  try {
    const userId = req.user.id;
    const { fcmToken } = req.body;

    if (!fcmToken) {
      return res.status(400).json({ error: 'fcmToken is required' });
    }

    await db.query('UPDATE users SET fcm_token = $1 WHERE id = $2', [fcmToken, userId]);
    res.json({ success: true, message: 'FCM token updated successfully' });
  } catch (err) {
    console.error('Update FCM token error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// ----------------------------------------------------
// 2. Services & Categories Endpoints
// ----------------------------------------------------

// Get Categories
app.get('/api/services/categories', async (req, res) => {
  try {
    const result = await db.query('SELECT * FROM categories ORDER BY id ASC');
    res.json(result.rows);
  } catch (err) {
    console.error('Get categories error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Get Services by Category ID
app.get('/api/services/category/:categoryId', async (req, res) => {
  try {
    const { categoryId } = req.params;
    const result = await db.query('SELECT * FROM services WHERE category_id = $1 ORDER BY id ASC', [categoryId]);
    res.json(result.rows);
  } catch (err) {
    console.error('Get services error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Get Service Detail by Service ID
app.get('/api/services/:id', async (req, res) => {
  try {
    const { id } = req.params;
    const result = await db.query('SELECT * FROM services WHERE id = $1', [id]);
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Service not found' });
    }
    res.json(result.rows[0]);
  } catch (err) {
    console.error('Get service detail error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// ----------------------------------------------------
// 3. Booking Endpoints (Customer)
// ----------------------------------------------------

// Create Booking (Customer)
app.post('/api/bookings', verifyJWT, async (req, res) => {
  try {
    const customerId = req.user.id;
    const { serviceId, scheduledTime, address } = req.body;

    if (!serviceId || !scheduledTime || !address) {
      return res.status(400).json({ error: 'serviceId, scheduledTime, and address are required' });
    }

    // Retrieve service to get base price
    const serviceResult = await db.query('SELECT * FROM services WHERE id = $1', [serviceId]);
    const service = serviceResult.rows[0];
    if (!service) {
      return res.status(404).json({ error: 'Service not found' });
    }

    // Get Service Category Name to search for providers
    const catResult = await db.query('SELECT name FROM categories WHERE id = $1', [service.category_id]);
    const categoryName = catResult.rows[0]?.name;

    // Create booking
    const bookingResult = await db.query(
      'INSERT INTO bookings (customer_id, service_id, scheduled_time, address, total_amount, status) VALUES ($1, $2, $3, $4, $5, $6) RETURNING *',
      [customerId, serviceId, scheduledTime, address, service.base_price, 'pending']
    );
    const booking = bookingResult.rows[0];
    console.log(`Booking created: ${booking.id} for service: ${service.name}`);

    // Push notification to all active providers matching the category
    if (categoryName) {
      const providersResult = await db.query(
        'SELECT p.id FROM providers p JOIN users u ON p.id = u.id WHERE p.service_type = $1 AND p.is_available = true',
        [categoryName]
      );
      
      const providers = providersResult.rows;
      console.log(`Notifying ${providers.length} available providers for "${categoryName}" category.`);
      
      for (const provider of providers) {
        await sendPushNotification(
          provider.id,
          'New Job Request Available!',
          `A new request for ${service.name} is available near you.`,
          { bookingId: booking.id }
        );
      }
    }

    res.status(201).json(booking);
  } catch (err) {
    console.error('Create booking error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Get Bookings for Customer
app.get('/api/bookings/customer', verifyJWT, async (req, res) => {
  try {
    const customerId = req.user.id;
    const result = await db.query('SELECT * FROM bookings WHERE customer_id = $1', [customerId]);
    res.json(result.rows);
  } catch (err) {
    console.error('Get customer bookings error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// ----------------------------------------------------
// 4. Provider Dashboard & Booking Management Endpoints
// ----------------------------------------------------

// Get available booking requests for Provider's matching service type
app.get('/api/provider/requests', verifyJWT, async (req, res) => {
  try {
    const providerId = req.user.id;
    
    // Get provider's service type
    const provResult = await db.query('SELECT service_type FROM providers WHERE id = $1', [providerId]);
    const provider = provResult.rows[0];
    if (!provider) {
      return res.status(403).json({ error: 'User is not registered as a service provider' });
    }

    // Find pending bookings matching provider category
    const result = await db.query(
      "SELECT b.*, s.name as service_name FROM bookings b JOIN services s ON b.service_id = s.id WHERE b.status = 'pending' AND s.category_id = (SELECT id FROM categories WHERE name = $1)",
      [provider.service_type]
    );

    res.json(result.rows);
  } catch (err) {
    console.error('Get provider requests error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Get current bookings for Provider
app.get('/api/bookings/provider', verifyJWT, async (req, res) => {
  try {
    const providerId = req.user.id;
    const result = await db.query('SELECT * FROM bookings WHERE provider_id = $1', [providerId]);
    res.json(result.rows);
  } catch (err) {
    console.error('Get provider bookings error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Accept booking request (Provider)
app.post('/api/provider/bookings/:bookingId/accept', verifyJWT, async (req, res) => {
  try {
    const providerId = req.user.id;
    const { bookingId } = req.params;

    // Check if booking is still pending
    const bookingResult = await db.query('SELECT status, customer_id FROM bookings WHERE id = $1', [bookingId]);
    const booking = bookingResult.rows[0];

    if (!booking) {
      return res.status(404).json({ error: 'Booking not found' });
    }

    if (booking.status !== 'pending') {
      return res.status(400).json({ error: 'This booking request is no longer available.' });
    }

    // Accept booking: assign provider and change status to 'assigned'
    const updateResult = await db.query(
      "UPDATE bookings SET status = 'assigned', provider_id = $1 WHERE id = $2 RETURNING *",
      [providerId, bookingId]
    );

    // Set provider availability to false
    await db.query('UPDATE providers SET is_available = false WHERE id = $1', [providerId]);

    // Send push notification to Customer
    await sendPushNotification(
      booking.customer_id,
      'Provider Assigned!',
      'A professional provider has been assigned and accepted your service booking request.',
      { bookingId }
    );

    res.json(updateResult.rows[0]);
  } catch (err) {
    console.error('Accept booking error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Reject booking request (Provider)
app.post('/api/provider/bookings/:bookingId/reject', verifyJWT, async (req, res) => {
  try {
    const providerId = req.user.id;
    const { bookingId } = req.params;
    
    // In our simplified logic, a reject just returns success. In a fully distributed queue
    // we would keep track of provider rejections. Here we just return success.
    res.json({ success: true, message: 'Booking request rejected' });
  } catch (err) {
    console.error('Reject booking error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Update Booking Status (Provider) - on_the_way, started, completed
app.post('/api/provider/bookings/:bookingId/status', verifyJWT, async (req, res) => {
  try {
    const providerId = req.user.id;
    const { bookingId } = req.params;
    const { status } = req.body; // 'on_the_way', 'started', 'completed'

    const allowedStatuses = ['on_the_way', 'started', 'completed'];
    if (!allowedStatuses.includes(status)) {
      return res.status(400).json({ error: 'Invalid status update. Allowed: on_the_way, started, completed' });
    }

    // Verify booking belongs to this provider
    const bookingResult = await db.query('SELECT customer_id, provider_id FROM bookings WHERE id = $1', [bookingId]);
    const booking = bookingResult.rows[0];

    if (!booking) {
      return res.status(404).json({ error: 'Booking not found' });
    }

    if (booking.provider_id !== providerId) {
      return res.status(403).json({ error: 'Unauthorized: Booking is not assigned to you' });
    }

    // Update status
    const updateResult = await db.query(
      'UPDATE bookings SET status = $1 WHERE id = $2 RETURNING *',
      [status, bookingId]
    );

    // If booking completed, make provider available again
    if (status === 'completed') {
      await db.query('UPDATE providers SET is_available = true WHERE id = $1', [providerId]);
    }

    // Send push notification to Customer
    let pushTitle = 'Booking Update';
    let pushBody = `Your booking status is now ${status}`;

    if (status === 'on_the_way') {
      pushTitle = 'Provider is on the way!';
      pushBody = 'Your service partner has started and is heading to your address.';
    } else if (status === 'started') {
      pushTitle = 'Service Started';
      pushBody = 'The service partner has arrived and has started working on your request.';
    } else if (status === 'completed') {
      pushTitle = 'Service Completed!';
      pushBody = 'The service partner has successfully completed the task. Please leave a review!';
    }

    await sendPushNotification(booking.customer_id, pushTitle, pushBody, { bookingId, status });

    res.json(updateResult.rows[0]);
  } catch (err) {
    console.error('Update status error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Update Provider Coordinates (for Postgres tracking table update)
app.post('/api/provider/location', verifyJWT, async (req, res) => {
  try {
    const providerId = req.user.id;
    const { lat, lng } = req.body;

    if (!lat || !lng) {
      return res.status(400).json({ error: 'lat and lng are required' });
    }

    await db.query(
      'UPDATE providers SET current_lat = $1, current_lng = $2, updated_at = NOW() WHERE id = $3 RETURNING *',
      [lat.toString(), lng.toString(), providerId]
    );

    res.json({ success: true, message: 'Provider location updated' });
  } catch (err) {
    console.error('Update provider location error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// ----------------------------------------------------
// 5. Booking Review Endpoint (Customer)
// ----------------------------------------------------

app.post('/api/bookings/:bookingId/review', verifyJWT, async (req, res) => {
  try {
    const customerId = req.user.id;
    const { bookingId } = req.params;
    const { rating, comment } = req.body;

    if (!rating) {
      return res.status(400).json({ error: 'rating is required' });
    }

    // Verify booking
    const bookingResult = await db.query(
      "SELECT * FROM bookings WHERE id = $1 AND customer_id = $2 AND status = 'completed'",
      [bookingId, customerId]
    );
    const booking = bookingResult.rows[0];

    if (!booking) {
      return res.status(400).json({ error: 'Booking must be completed and belong to the customer to review' });
    }

    if (!booking.provider_id) {
      return res.status(400).json({ error: 'No provider assigned to this booking' });
    }

    // Insert review
    const reviewResult = await db.query(
      'INSERT INTO reviews (booking_id, customer_id, provider_id, rating, comment) VALUES ($1, $2, $3, $4, $5) RETURNING *',
      [bookingId, customerId, booking.provider_id, rating, comment || '']
    );

    // Calculate new average rating for the provider
    const ratingResult = await db.query(
      'SELECT AVG(rating)::numeric(3,2) as avg_rating FROM reviews WHERE provider_id = $1',
      [booking.provider_id]
    );
    const newRating = ratingResult.rows[0]?.avg_rating || 5.00;

    await db.query('UPDATE providers SET rating = $1 WHERE id = $2', [newRating, booking.provider_id]);

    res.status(201).json(reviewResult.rows[0]);
  } catch (err) {
    console.error('Post review error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// ----------------------------------------------------
// 6. User Profile Endpoints
// ----------------------------------------------------

// Get profile details
app.get('/api/profile', verifyJWT, async (req, res) => {
  try {
    const userId = req.user.id;
    
    const userResult = await db.query('SELECT id, phone, name, email, role, created_at FROM users WHERE id = $1', [userId]);
    const user = userResult.rows[0];

    if (!user) {
      return res.status(404).json({ error: 'User not found' });
    }

    // If provider, get provider details
    if (user.role === 'provider') {
      const providerResult = await db.query('SELECT * FROM providers WHERE id = $1', [userId]);
      return res.json({
        ...user,
        provider_details: providerResult.rows[0] || null
      });
    }

    res.json(user);
  } catch (err) {
    console.error('Get profile error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Update Profile Details
app.put('/api/profile', verifyJWT, async (req, res) => {
  try {
    const userId = req.user.id;
    const { name, email } = req.body;

    const result = await db.query(
      'UPDATE users SET name = COALESCE($1, name), email = COALESCE($2, email) WHERE id = $3 RETURNING id, phone, name, email, role, created_at',
      [name, email, userId]
    );

    res.json(result.rows[0]);
  } catch (err) {
    console.error('Update profile error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// ----------------------------------------------------
// 7. Notifications Endpoints
// ----------------------------------------------------

// Get Notifications
app.get('/api/notifications', verifyJWT, async (req, res) => {
  try {
    const userId = req.user.id;
    const result = await db.query(
      'SELECT * FROM notifications WHERE user_id = $1 ORDER BY created_at DESC',
      [userId]
    );
    res.json(result.rows);
  } catch (err) {
    console.error('Get notifications error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Mark all notifications as read
app.post('/api/notifications/read', verifyJWT, async (req, res) => {
  try {
    const userId = req.user.id;
    await db.query('UPDATE notifications SET is_read = true WHERE user_id = $1', [userId]);
    res.json({ success: true, message: 'Notifications marked as read' });
  } catch (err) {
    console.error('Mark read notifications error:', err.message);
    res.status(500).json({ error: 'Internal Server Error' });
  }
});

// Start Server
const server = app.listen(PORT, '0.0.0.0', () => {
  console.log(`DoorStep backend server running on port ${PORT}`);
});

server.on('error', (err) => {
  console.error('Server error:', err);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection at:', promise, 'reason:', reason);
});

process.on('uncaughtException', (err) => {
  console.error('Uncaught Exception:', err);
});
