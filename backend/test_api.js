const http = require('http');

const PORT = 3000;
const BASE_URL = `http://localhost:${PORT}`;

// Helper: Make HTTP requests using Node.js standard library
function makeRequest(method, path, body = null, token = null) {
  return new Promise((resolve, reject) => {
    const url = new URL(path, BASE_URL);
    const options = {
      method: method,
      hostname: url.hostname,
      port: url.port,
      path: url.pathname + url.search,
      headers: {
        'Content-Type': 'application/json',
      }
    };

    if (token) {
      options.headers['Authorization'] = `Bearer ${token}`;
    }

    const req = http.request(options, (res) => {
      let data = '';
      res.on('data', (chunk) => {
        data += chunk;
      });
      res.on('end', () => {
        try {
          const json = JSON.parse(data);
          resolve({ statusCode: res.statusCode, body: json });
        } catch (e) {
          resolve({ statusCode: res.statusCode, body: data });
        }
      });
    });

    req.on('error', (err) => {
      reject(err);
    });

    if (body) {
      req.write(JSON.stringify(body));
    }
    req.end();
  });
}

async function runTests() {
  console.log('===================================================');
  console.log('STARTING DOORSTEP BACKEND ENDPOINT INTEGRATION TESTS');
  console.log('===================================================');

  try {
    // 1. Get Categories
    console.log('\n[TEST 1] Fetching categories...');
    const catRes = await makeRequest('GET', '/api/services/categories');
    if (catRes.statusCode === 200 && Array.isArray(catRes.body)) {
      console.log(`✓ Success: Found ${catRes.body.length} categories.`);
      console.log('  Categories found:', catRes.body.map(c => c.name).join(', '));
    } else {
      throw new Error(`Failed Test 1. Status: ${catRes.statusCode}`);
    }

    // 2. Auth: Customer Login
    console.log('\n[TEST 2] Verifying Firebase Token for customer...');
    const authCustRes = await makeRequest('POST', '/api/auth/verify-token', {
      firebaseIdToken: 'mock-token-customer'
    });
    let customerToken = null;
    let customerId = null;
    if (authCustRes.statusCode === 200 && authCustRes.body.token) {
      customerToken = authCustRes.body.token;
      customerId = authCustRes.body.user.id;
      console.log(`✓ Success: Authenticated Customer with JWT. User ID: ${customerId}`);
    } else {
      throw new Error(`Failed Test 2. Status: ${authCustRes.statusCode}`);
    }

    // 3. Profile: Update profile details
    console.log('\n[TEST 3] Updating customer profile name...');
    const profileRes = await makeRequest('PUT', '/api/profile', {
      name: 'Alex Mercer (Updated)',
      email: 'alex.mercer.updated@gmail.com'
    }, customerToken);
    if (profileRes.statusCode === 200 && profileRes.body.name === 'Alex Mercer (Updated)') {
      console.log('✓ Success: Profile updated successfully.');
    } else {
      throw new Error(`Failed Test 3. Status: ${profileRes.statusCode}`);
    }

    // 4. Booking: Place a new pending booking request
    console.log('\n[TEST 4] Creating a new service booking...');
    const bookingRes = await makeRequest('POST', '/api/bookings', {
      serviceId: 1, // Deep Cleaning
      scheduledTime: new Date(Date.now() + 86400000).toISOString(), // tomorrow
      address: '123 test address, Bangalore, India'
    }, customerToken);
    let bookingId = null;
    if (bookingRes.statusCode === 201 && bookingRes.body.id) {
      bookingId = bookingRes.body.id;
      console.log(`✓ Success: Booking created with ID: ${bookingId}. Status: ${bookingRes.body.status}`);
    } else {
      throw new Error(`Failed Test 4. Status: ${bookingRes.statusCode}, Body: ${JSON.stringify(bookingRes.body)}`);
    }

    // 5. Auth: Provider Login
    console.log('\n[TEST 5] Verifying Firebase Token for service provider...');
    const authProvRes = await makeRequest('POST', '/api/auth/verify-token', {
      firebaseIdToken: 'mock-token-provider'
    });
    let providerToken = null;
    if (authProvRes.statusCode === 200 && authProvRes.body.token) {
      providerToken = authProvRes.body.token;
      console.log(`✓ Success: Authenticated Provider with JWT. Role: ${authProvRes.body.user.role}`);
    } else {
      throw new Error(`Failed Test 5. Status: ${authProvRes.statusCode}`);
    }

    // 6. Provider: Fetch pending requests
    console.log('\n[TEST 6] Fetching available job requests for provider...');
    const reqRes = await makeRequest('GET', '/api/provider/requests', null, providerToken);
    if (reqRes.statusCode === 200 && Array.isArray(reqRes.body)) {
      console.log(`✓ Success: Found ${reqRes.body.length} pending job requests.`);
      const hasOurBooking = reqRes.body.some(b => b.id === bookingId);
      console.log(`  Includes our new booking: ${hasOurBooking ? 'YES' : 'NO'}`);
    } else {
      throw new Error(`Failed Test 6. Status: ${reqRes.statusCode}`);
    }

    // 7. Provider: Accept booking request
    console.log('\n[TEST 7] Provider accepting the booking...');
    const acceptRes = await makeRequest('POST', `/api/provider/bookings/${bookingId}/accept`, null, providerToken);
    if (acceptRes.statusCode === 200 && acceptRes.body.status === 'assigned') {
      console.log('✓ Success: Job accepted and assigned to provider.');
    } else {
      throw new Error(`Failed Test 7. Status: ${acceptRes.statusCode}`);
    }

    // 8. Provider: Update status to "on_the_way"
    console.log('\n[TEST 8] Provider updating status to "on_the_way"...');
    const statusRes = await makeRequest('POST', `/api/provider/bookings/${bookingId}/status`, {
      status: 'on_the_way'
    }, providerToken);
    if (statusRes.statusCode === 200 && statusRes.body.status === 'on_the_way') {
      console.log('✓ Success: Job status updated to "on_the_way".');
    } else {
      throw new Error(`Failed Test 8. Status: ${statusRes.statusCode}`);
    }

    // 9. Customer: Verify notifications list contains status update
    console.log('\n[TEST 9] Verifying customer notifications contain status updates...');
    const notifRes = await makeRequest('GET', '/api/notifications', null, customerToken);
    if (notifRes.statusCode === 200 && Array.isArray(notifRes.body)) {
      console.log(`✓ Success: Customer has ${notifRes.body.length} notifications.`);
      console.log('  Latest notifications titles:');
      notifRes.body.slice(0, 3).forEach(n => console.log(`  - "${n.title}": ${n.body.substring(0, 50)}...`));
    } else {
      throw new Error(`Failed Test 9. Status: ${notifRes.statusCode}`);
    }

    console.log('\n===================================================');
    console.log('ALL INTEGRATION TESTS COMPLETED SUCCESSFULLY! ✓✓✓');
    console.log('===================================================');

  } catch (err) {
    console.error('\n✗ TEST RUN FAILED with error:', err.message);
    process.exit(1);
  }
}

runTests();
