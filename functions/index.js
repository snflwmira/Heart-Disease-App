const functions = require("firebase-functions");
const admin = require("firebase-admin");
const sgMail = require("@sendgrid/mail");

admin.initializeApp();

// Set your SendGrid API key from environment variable
sgMail.setApiKey(functions.config().sendgrid.key);

exports.sendEmailOTP = functions.https.onCall(
    async (data, context) => {
      const {email, otp} = data;

      // Validate input
      if (!email || !otp) {
        throw new functions.https.HttpsError("invalid-argument",
            "Email and OTP are required");
      }

      // Validate email format
      const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
      if (!emailRegex.test(email)) {
        throw new functions.https.HttpsError("invalid-argument",
            "Invalid email format");
      }

      // Validate OTP format (6 digits)
      if (!/^\d{6}$/.test(otp)) {
        throw new functions.https.HttpsError("invalid-argument",
            "OTP must be 6 digits");
      }

      const msg = {
        to: email,
        from: "baemirah10@gmail.com",
        subject: "Your Verification Code",
        text: `Your verification code is: ${otp}. ` +
            "This code will expire in 5 minutes.",
        html: `
          <div style="text-align: center; padding: 20px;">
            <h2>Email Verification</h2>
            <p>Your verification code:</p>
            <div style="background: #f0f8ff; padding: 15px; margin: 20px 0;">
              <h1 style="color: #007bff; font-size: 32px; margin: 0;">
                ${otp}
              </h1>
            </div>
            <p>This code expires in 5 minutes.</p>
          </div>
        `,
      };

      try {
        await sgMail.send(msg);

        // Log success (optional)
        console.log(`OTP email sent successfully to ${email}`);

        return {
          success: true,
          message: "OTP sent successfully",
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
        };
      } catch (error) {
        console.error("Error sending email:", error);

        // Handle different SendGrid errors
        if (error.code === 401) {
          throw new functions.https.HttpsError("unauthenticated",
              "Invalid SendGrid API key");
        } else if (error.code === 403) {
          throw new functions.https.HttpsError("permission-denied",
              "SendGrid sender not verified");
        } else {
          throw new functions.https.HttpsError("internal",
              "Failed to send email");
        }
      }
    });

// Optional: Function to clean up expired OTP records
/* exports.cleanupExpiredOTPs = functions.pubsub.schedule("every 1 hours")
    .onRun(async (context) => {
      const now = admin.firestore.Timestamp.now();
      const expiredOTPs = await admin.firestore()
          .collection("email_verifications")
          .where("expiresAt", "<", now)
          .get();

      const batch = admin.firestore().batch();
      expiredOTPs.docs.forEach((doc) => {
        batch.delete(doc.ref);
      });

      await batch.commit();
      console.log(`Cleaned up ${expiredOTPs.size} expired OTP records`);

      return null;
    }); */
