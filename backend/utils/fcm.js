const admin = require('firebase-admin');
const db = require('../config/db');

async function sendPushNotification(userId, title, body, data = {}) {
  try {
    // 1. Log the notification in the notifications table so it's visible in the app
    await db.query(
      'INSERT INTO notifications (user_id, title, body, is_read) VALUES ($1, $2, $3, $4)',
      [userId, title, body, false]
    );

    // 2. Fetch the user's FCM token
    const userResult = await db.query('SELECT fcm_token FROM users WHERE id = $1', [userId]);
    const fcmToken = userResult.rows[0]?.fcm_token;

    console.log(`[PUSH NOTIFICATION TRIGGERED] To User ID: ${userId}`);
    console.log(`Title: "${title}"`);
    console.log(`Body: "${body}"`);
    console.log(`Data:`, data);

    if (!fcmToken) {
      console.log('No FCM token registered for this user. Pushed to in-app notification list only.');
      return { success: true, method: 'in-app-only' };
    }

    // 3. Send using Firebase Admin if initialized
    if (admin.apps.length > 0) {
      const message = {
        token: fcmToken,
        notification: { title, body },
        data: {
          ...data,
          click_action: 'FLUTTER_NOTIFICATION_CLICK'
        }
      };
      
      const response = await admin.messaging().send(message);
      console.log('Successfully sent FCM push notification:', response);
      return { success: true, method: 'fcm', response };
    } else {
      console.log('[SIMULATION] FCM not initialized. Push skipped. Pushed to database only.');
      return { success: true, method: 'simulated' };
    }
  } catch (err) {
    console.error('Error sending push notification:', err.message);
    return { success: false, error: err.message };
  }
}

module.exports = {
  sendPushNotification
};
