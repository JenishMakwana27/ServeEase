const db = require('./config/db');

db.query('SELECT * FROM users WHERE firebase_uid = $1', ['mock-uid-customer-123'])
  .then(r => console.log('Rows:', r.rows))
  .catch(e => console.error('Error:', e.message));