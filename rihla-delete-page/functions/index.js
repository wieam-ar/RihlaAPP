const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

/**
 * Cloud Function triggered automatically when a new deletion request is submitted.
 * Process:
 * 1. Resolves user by email via Firebase Auth Admin SDK.
 * 2. Deletes the user's Firestore data record (e.g. users/{uid}).
 * 3. Deletes the user from Firebase Authentication.
 * 4. Updates request status to 'completed' with timestamp.
 */
exports.processAccountDeletionRequest = functions.firestore
  .document('deletion_requests/{requestId}')
  .onCreate(async (snap, context) => {
    const data = snap.data();
    const email = data.email;
    const requestId = context.params.requestId;

    if (!email) {
      return snap.ref.update({
        status: 'failed',
        error: 'No email provided in deletion request',
        processedAt: admin.firestore.FieldValue.serverTimestamp()
      });
    }

    try {
      console.log(`Processing account deletion for email: ${email}`);

      // 1. Fetch user by email
      const userRecord = await admin.auth().getUserByEmail(email);
      const uid = userRecord.uid;

      // 2. Delete user's Firestore document (if exists)
      const userDocRef = admin.firestore().collection('users').doc(uid);
      await userDocRef.delete();

      // 3. Delete user from Firebase Auth
      await admin.auth().deleteUser(uid);

      console.log(`Successfully deleted Firebase Auth user & Firestore doc for UID: ${uid}`);

      // 4. Update request status
      return snap.ref.update({
        uid: uid,
        status: 'completed',
        processedAt: admin.firestore.FieldValue.serverTimestamp()
      });

    } catch (error) {
      console.error(`Error processing deletion for ${email}:`, error);

      if (error.code === 'auth/user-not-found') {
        return snap.ref.update({
          status: 'user_not_found',
          message: 'No active Firebase Auth user found with this email',
          processedAt: admin.firestore.FieldValue.serverTimestamp()
        });
      }

      return snap.ref.update({
        status: 'error',
        error: error.message || 'Unknown processing error',
        processedAt: admin.firestore.FieldValue.serverTimestamp()
      });
    }
  });
