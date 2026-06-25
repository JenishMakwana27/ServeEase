const jwt = require('jsonwebtoken');
const admin = require('firebase-admin');
const path = require('path');
require('dotenv').config();

// Initialize Firebase Admin SDK if service account path is provided
let firebaseInitialized = false;
if (process.env.FIREBASE_SERVICE_ACCOUNT_PATH) {
  try {
    const serviceAccountPath = path.resolve(process.cwd(), process.env.FIREBASE_SERVICE_ACCOUNT_PATH);
    const serviceAccount = require(serviceAccountPath);
    admin.initializeApp({
      credential: admin.credential.cert(serviceAccount)
    });
    firebaseInitialized = true;
    console.log('Firebase Admin SDK initialized successfully.');
  } catch (err) {
    console.error('Failed to initialize Firebase Admin SDK from path:', process.env.FIREBASE_SERVICE_ACCOUNT_PATH, err.message);
  }
}

// Middleware: Verify JWT (for standard API calls)
function verifyJWT(req, res, next) {
  const authHeader = req.headers['authorization'];
  if (!authHeader) {
    return res.status(401).json({ error: 'No authorization header provided' });
  }

  const token = authHeader.split(' ')[1];
  if (!token) {
    return res.status(401).json({ error: 'Bearer token format invalid' });
  }

  try {
    const decoded = jwt.verify(token, process.env.JWT_SECRET || 'doorstep_secret');
    req.user = decoded;
    next();
  } catch (err) {
    return res.status(403).json({ error: 'Invalid or expired access token' });
  }
}

// Middleware: Verify Firebase ID Token
async function verifyFirebaseToken(req, res, next) {
  const { firebaseIdToken } = req.body;
  if (!firebaseIdToken) {
    return res.status(400).json({ error: 'Firebase ID token is required' });
  }

  // Bypass for local testing/demo if configured
  if (process.env.BYPASS_FIREBASE_AUTH === 'true') {
    console.log('[AUTH] Bypassing Firebase Auth. Using mock token parsing.');
    
    // Create mock user details based on the token sent
    let mockUid = 'mock-uid-customer-123';
    let mockPhone = '+919876543210';
    let mockName = 'Alex Mercer';
    let mockEmail = 'alex.mercer@gmail.com';

    if (firebaseIdToken.includes('provider')) {
      mockUid = 'provider-uuid-1111-1111'; // matches our mock provider seed in db.js
      mockPhone = '+919999999991';
      mockName = 'John Doe (Elite Cleaning)';
      mockEmail = 'john.cleaning@doorstep.com';
    } else if (firebaseIdToken.includes('provider2')) {
      mockUid = 'provider-uuid-2222-2222';
      mockPhone = '+919999999992';
      mockName = 'Sam Smith (Zap Electricians)';
      mockEmail = 'sam.electric@doorstep.com';
    } else if (firebaseIdToken.includes('new-user')) {
      // simulate a completely new user
      mockUid = 'new-mock-uid-' + Date.now();
      mockPhone = firebaseIdToken.split('-').pop(); // extract phone suffix from token e.g. mock-token-new-user-+918888888888
      if (!mockPhone.startsWith('+')) mockPhone = '+918888888888';
      mockName = null;
      mockEmail = null;
    }

    req.firebaseUser = {
      uid: mockUid,
      phone_number: mockPhone,
      name: mockName,
      email: mockEmail
    };
    return next();
  }

  if (!firebaseInitialized) {
    return res.status(500).json({ error: 'Firebase Admin SDK is not initialized and BYPASS_FIREBASE_AUTH is false.' });
  }

  try {
    const decodedToken = await admin.auth().verifyIdToken(firebaseIdToken);
    req.firebaseUser = {
      uid: decodedToken.uid,
      phone_number: decodedToken.phone_number,
      name: decodedToken.name || null,
      email: decodedToken.email || null
    };
    next();
  } catch (err) {
    console.error('Firebase token verification error:', err.message);
    res.status(401).json({ error: 'Invalid Firebase ID token' });
  }
}

module.exports = {
  verifyJWT,
  verifyFirebaseToken
};
